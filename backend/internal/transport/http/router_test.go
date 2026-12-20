package http

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"poland-backend/internal/config"
)

// These requests stay inside Fiber. No external API or database is used.
func TestCoachRequiresLogin(t *testing.T) {
	app := NewRouter(&config.Config{DataDir: t.TempDir()}, nil, nil, nil, nil, nil)
	for _, endpoint := range []struct{ method, path string }{
		{http.MethodGet, "quota"},
		{http.MethodPost, "managed-chat"},
		{http.MethodPost, "explain"},
		{http.MethodPost, "chat"},
		{http.MethodPost, "practice"},
	} {
		t.Run(endpoint.path, func(t *testing.T) {
			req := httptest.NewRequest(endpoint.method, "/api/v1/coach/"+endpoint.path, nil)
			res, err := app.Test(req)
			if err != nil {
				t.Fatal(err)
			}
			defer res.Body.Close()
			if res.StatusCode != http.StatusUnauthorized {
				t.Fatalf("want 401 before contacting the coach, got %d", res.StatusCode)
			}
		})
	}
}

func TestCoachWebPreflight(t *testing.T) {
	const trusted = "https://learn.example.org"
	cfg := &config.Config{DataDir: t.TempDir(), AllowedOrigins: map[string]bool{trusted: true}}
	app := NewRouter(cfg, nil, nil, nil, nil, nil)
	headers := []string{"Authorization", "Content-Type", "X-Coach-User", "X-Idempotency-Key", "X-Request-Id"}
	for _, origin := range []string{trusted, "https://other.example.org"} {
		t.Run(origin, func(t *testing.T) {
			req := httptest.NewRequest(http.MethodOptions, "/api/v1/coach/managed-chat", nil)
			req.Header.Set("Origin", origin)
			req.Header.Set("Access-Control-Request-Method", http.MethodPost)
			req.Header.Set("Access-Control-Request-Headers", strings.Join(headers, ", "))
			res, err := app.Test(req)
			if err != nil {
				t.Fatal(err)
			}
			defer res.Body.Close()
			if res.StatusCode != http.StatusNoContent || !strings.Contains(res.Header.Get("Vary"), "Origin") {
				t.Fatalf("unexpected preflight response: %s %v", res.Status, res.Header)
			}
			got := res.Header.Get("Access-Control-Allow-Origin")
			if origin != trusted {
				if got != "" {
					t.Fatalf("unexpected allowed origin %q", got)
				}
				return
			}
			if got != trusted {
				t.Fatalf("want %q, got %q", trusted, got)
			}
			allowed := strings.ToLower(res.Header.Get("Access-Control-Allow-Headers"))
			for _, name := range headers {
				if !strings.Contains(allowed, strings.ToLower(name)) {
					t.Errorf("missing client header %q", name)
				}
			}
		})
	}
}
