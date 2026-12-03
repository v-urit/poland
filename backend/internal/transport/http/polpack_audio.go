package http

import (
	"encoding/binary"
	"encoding/json"
	"io"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"sync"

	"github.com/gofiber/fiber/v2"
)

type polpackEntryRef struct {
	packPath string
	start    int64
	length   int64
}

type polpackLangIndex struct {
	sig   string
	clips map[string]polpackEntryRef
}

type PolpackAudioServer struct {
	audioRoot string
	mu        sync.RWMutex
	cache     map[string]*polpackLangIndex
}

var (
	validLangRe = regexp.MustCompile(`^[a-z]{2}$`)
	validClipRe = regexp.MustCompile(`^[a-zA-Z0-9_\-]+$`)
)

func NewPolpackAudioServer(audioRoot string) *PolpackAudioServer {
	return &PolpackAudioServer{
		audioRoot: audioRoot,
		cache:     make(map[string]*polpackLangIndex),
	}
}

func (p *PolpackAudioServer) loadLangIndex(lang string) map[string]polpackEntryRef {
	packsDir := filepath.Join(p.audioRoot, lang, "packs")
	entries, err := os.ReadDir(packsDir)
	if err != nil {
		return nil
	}
	var packNames []string
	var sigParts []string
	for _, e := range entries {
		if e.IsDir() || !strings.HasSuffix(e.Name(), ".polpack") {
			continue
		}
		packNames = append(packNames, e.Name())
	}
	sort.Strings(packNames)
	for _, name := range packNames {
		if info, err := os.Stat(filepath.Join(packsDir, name)); err == nil {
			sigParts = append(sigParts, name+":"+strconv.FormatInt(info.Size(), 10)+":"+strconv.FormatInt(info.ModTime().Unix(), 10))
		}
	}
	sig := strings.Join(sigParts, "|")

	p.mu.RLock()
	if cached, ok := p.cache[lang]; ok && cached.sig == sig {
		p.mu.RUnlock()
		return cached.clips
	}
	p.mu.RUnlock()

	clips := make(map[string]polpackEntryRef)
	for _, name := range packNames {
		fullPath := filepath.Join(packsDir, name)
		f, err := os.Open(fullPath)
		if err != nil {
			continue
		}
		prefix := make([]byte, 12)
		if _, err := io.ReadFull(f, prefix); err != nil || string(prefix[:8]) != "POLPACK1" {
			_ = f.Close()
			continue
		}
		headerLen := binary.BigEndian.Uint32(prefix[8:12])
		if headerLen == 0 || headerLen > 64*1024*1024 {
			_ = f.Close()
			continue
		}
		headerBuf := make([]byte, headerLen)
		if _, err := io.ReadFull(f, headerBuf); err != nil {
			_ = f.Close()
			continue
		}
		_ = f.Close()

		var parsed struct {
			Entries []struct {
				Key    string `json:"key"`
				Offset int64  `json:"offset"`
				Length int64  `json:"length"`
			} `json:"entries"`
		}
		if err := json.Unmarshal(headerBuf, &parsed); err != nil {
			continue
		}
		payloadBase := int64(12) + int64(headerLen)
		for _, item := range parsed.Entries {
			if item.Key == "" || item.Length <= 0 {
				continue
			}
			clips[item.Key] = polpackEntryRef{
				packPath: fullPath,
				start:    payloadBase + item.Offset,
				length:   item.Length,
			}
		}
	}

	p.mu.Lock()
	p.cache[lang] = &polpackLangIndex{sig: sig, clips: clips}
	p.mu.Unlock()
	return clips
}

func (p *PolpackAudioServer) ServeClip(c *fiber.Ctx) error {
	lang := strings.ToLower(strings.TrimSpace(c.Params("lang")))
	file := strings.TrimSpace(c.Params("file"))
	if !validLangRe.MatchString(lang) || !strings.HasSuffix(file, ".mp3") {
		return c.Next()
	}
	clipKey := strings.TrimSuffix(file, ".mp3")
	if !validClipRe.MatchString(clipKey) {
		return c.Next()
	}
	// Prefer loose MP3 file if present on disk
	loosePath := filepath.Join(p.audioRoot, lang, file)
	if info, err := os.Stat(loosePath); err == nil && !info.IsDir() {
		return c.Next()
	}
	index := p.loadLangIndex(lang)
	if index == nil {
		return c.Next()
	}
	ref, ok := index[clipKey]
	if !ok {
		return c.Next()
	}

	f, err := os.Open(ref.packPath)
	if err != nil {
		return c.Next()
	}
	defer f.Close()

	buf := make([]byte, ref.length)
	if _, err := f.ReadAt(buf, ref.start); err != nil {
		return c.Next()
	}
	c.Set("Content-Type", "audio/mpeg")
	c.Set("Cache-Control", "public, max-age=31536000, immutable")
	return c.Status(fiber.StatusOK).Send(buf)
}
