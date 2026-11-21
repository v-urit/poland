package auth

import (
	"context"
	"crypto"
	"crypto/hmac"
	"crypto/rsa"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"math/big"
	"net/http"
	"strconv"
	"strings"
	"sync"
	"time"
)

const defaultGoogleCertsURL = "https://www.googleapis.com/oauth2/v3/certs"

type googleJWK struct {
	Kid string `json:"kid"`
	Kty string `json:"kty"`
	Alg string `json:"alg"`
	Use string `json:"use"`
	N   string `json:"n"`
	E   string `json:"e"`
}

type googleJWKSResponse struct {
	Keys []googleJWK `json:"keys"`
}

type GoogleIDClaims struct {
	Iss           string `json:"iss"`
	Aud           string `json:"aud"`
	Sub           string `json:"sub"`
	Email         string `json:"email"`
	EmailVerified bool   `json:"email_verified"`
	Name          string `json:"name"`
	GivenName     string `json:"given_name"`
	Picture       string `json:"picture"`
	Nonce         string `json:"nonce"`
	Iat           int64  `json:"iat"`
	Exp           int64  `json:"exp"`
}

type GoogleTokenVerifier struct {
	allowedAuds  map[string]bool
	certsURL     string
	httpClient   *http.Client
	mu           sync.RWMutex
	keys         map[string]*rsa.PublicKey
	cacheExpires time.Time
}

func NewGoogleTokenVerifier(clientIDs []string, client *http.Client) *GoogleTokenVerifier {
	auds := make(map[string]bool, len(clientIDs))
	for _, id := range clientIDs {
		clean := strings.TrimSpace(id)
		if clean != "" {
			auds[clean] = true
		}
	}
	return &GoogleTokenVerifier{
		allowedAuds: auds,
		certsURL:    defaultGoogleCertsURL,
		httpClient:  client,
		keys:        make(map[string]*rsa.PublicKey),
	}
}

func (v *GoogleTokenVerifier) Configured() bool {
	return len(v.allowedAuds) > 0
}

func (v *GoogleTokenVerifier) Verify(ctx context.Context, idToken, expectedRawNonce string) (*GoogleIDClaims, error) {
	if !v.Configured() {
		return nil, errors.New("ورود با گوگل روی سرور پیکربندی نشده است (GOOGLE_WEB_CLIENT_ID تنظیم نشده)")
	}
	parts := strings.Split(strings.TrimSpace(idToken), ".")
	if len(parts) != 3 {
		return nil, errors.New("توکن گوگل نامعتبر است")
	}

	headerBytes, err := base64.RawURLEncoding.DecodeString(parts[0])
	if err != nil {
		return nil, errors.New("ساختار هدر توکن گوگل نامعتبر است")
	}
	var header struct {
		Alg string `json:"alg"`
		Kid string `json:"kid"`
	}
	if err := json.Unmarshal(headerBytes, &header); err != nil {
		return nil, errors.New("هدر توکن گوگل قابل خواندن نیست")
	}
	if header.Alg != "RS256" || header.Kid == "" {
		return nil, errors.New("الگوریتم امضای توکن گوگل پشتیبانی نمی‌شود")
	}

	pubKey, err := v.getPublicKey(ctx, header.Kid)
	if err != nil {
		return nil, fmt.Errorf("خطا در تأیید کلید عمومی گوگل: %w", err)
	}

	sigBytes, err := base64.RawURLEncoding.DecodeString(parts[2])
	if err != nil {
		return nil, errors.New("امضای توکن گوگل نامعتبر است")
	}
	unsigned := parts[0] + "." + parts[1]
	digest := sha256.Sum256([]byte(unsigned))
	if err := rsa.VerifyPKCS1v15(pubKey, crypto.SHA256, digest[:], sigBytes); err != nil {
		return nil, errors.New("امضای رمزنگاری توکن گوگل تأیید نشد")
	}

	payloadBytes, err := base64.RawURLEncoding.DecodeString(parts[1])
	if err != nil {
		return nil, errors.New("محتوای توکن گوگل نامعتبر است")
	}
	var claims GoogleIDClaims
	if err := json.Unmarshal(payloadBytes, &claims); err != nil {
		return nil, errors.New("اطلاعات حساب گوگل قابل خواندن نیست")
	}

	if claims.Iss != "https://accounts.google.com" && claims.Iss != "accounts.google.com" {
		return nil, errors.New("صادرکننده توکن گوگل معتبر نیست")
	}
	if !v.allowedAuds[claims.Aud] {
		return nil, errors.New("شناسه Client ID توکن گوگل با سرور مطابقت ندارد")
	}
	now := time.Now().Unix()
	if claims.Exp <= now-60 {
		return nil, errors.New("توکن ورود گوگل منقضی شده است؛ دوباره تلاش کنید")
	}
	if claims.Iat > now+300 {
		return nil, errors.New("زمان صدور توکن گوگل نامعتبر است")
	}
	if claims.Sub == "" {
		return nil, errors.New("شناسه کاربر گوگل خالی است")
	}
	if claims.Email != "" && !claims.EmailVerified {
		return nil, errors.New("ایمیل حساب گوگل تأیید نشده است")
	}

	if expectedRawNonce != "" {
		expectedHashed := SHA256Hex(expectedRawNonce)
		if !hmac.Equal([]byte(claims.Nonce), []byte(expectedHashed)) &&
			!hmac.Equal([]byte(claims.Nonce), []byte(expectedRawNonce)) {
			return nil, errors.New("کد امنیتی نشست (Nonce) مطابقت ندارد")
		}
	}

	return &claims, nil
}

func (v *GoogleTokenVerifier) getPublicKey(ctx context.Context, kid string) (*rsa.PublicKey, error) {
	v.mu.RLock()
	if time.Now().Before(v.cacheExpires) {
		if k, ok := v.keys[kid]; ok {
			v.mu.RUnlock()
			return k, nil
		}
	}
	v.mu.RUnlock()

	if err := v.refreshKeys(ctx); err != nil {
		return nil, err
	}

	v.mu.RLock()
	defer v.mu.RUnlock()
	if k, ok := v.keys[kid]; ok {
		return k, nil
	}
	return nil, errors.New("کلید امضای گوگل یافت نشد")
}

func (v *GoogleTokenVerifier) refreshKeys(ctx context.Context) error {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, v.certsURL, nil)
	if err != nil {
		return err
	}
	resp, err := v.httpClient.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return fmt.Errorf("JWKS HTTP %d", resp.StatusCode)
	}
	body, err := io.ReadAll(io.LimitReader(resp.Body, 512*1024))
	if err != nil {
		return err
	}
	var jwks googleJWKSResponse
	if err := json.Unmarshal(body, &jwks); err != nil {
		return err
	}

	parsed := make(map[string]*rsa.PublicKey, len(jwks.Keys))
	for _, k := range jwks.Keys {
		if k.Kty != "RSA" || k.Kid == "" || k.N == "" || k.E == "" {
			continue
		}
		nBytes, err := base64.RawURLEncoding.DecodeString(k.N)
		if err != nil {
			continue
		}
		eBytes, err := base64.RawURLEncoding.DecodeString(k.E)
		if err != nil {
			continue
		}
		var eInt int
		for _, b := range eBytes {
			eInt = (eInt << 8) | int(b)
		}
		if eInt <= 0 {
			continue
		}
		parsed[k.Kid] = &rsa.PublicKey{
			N: new(big.Int).SetBytes(nBytes),
			E: eInt,
		}
	}
	if len(parsed) == 0 {
		return errors.New("هیچ کلید معتبری از گوگل دریافت نشد")
	}

	ttl := time.Hour
	if cc := resp.Header.Get("Cache-Control"); cc != "" {
		for _, part := range strings.Split(cc, ",") {
			part = strings.TrimSpace(part)
			if strings.HasPrefix(part, "max-age=") {
				if secs, err := strconv.Atoi(strings.TrimPrefix(part, "max-age=")); err == nil && secs > 60 {
					ttl = time.Duration(secs) * time.Second
				}
			}
		}
	}

	v.mu.Lock()
	v.keys = parsed
	v.cacheExpires = time.Now().Add(ttl)
	v.mu.Unlock()
	return nil
}
