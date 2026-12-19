package http

import (
	"crypto/sha256"
	"embed"
	"encoding/binary"
	"fmt"

	"github.com/gofiber/fiber/v2"
)

// Each shard contains consecutive RIFF WebP files. The app requests only
// the digests needed for its course, including shared cross-course assets.
//go:embed artpacks/*.pack
var artShards embed.FS

func lessonArtIndex() map[string][]byte {
	files, err := artShards.ReadDir("artpacks")
	if err != nil {
		panic(err)
	}
	index := make(map[string][]byte)
	for _, f := range files {
		raw, err := artShards.ReadFile("artpacks/" + f.Name())
		if err != nil {
			panic(err)
		}
		for len(raw) > 0 {
			if len(raw) < 12 || string(raw[:4]) != "RIFF" || string(raw[8:12]) != "WEBP" {
				panic("invalid lesson art in " + f.Name())
			}
			n := int(binary.LittleEndian.Uint32(raw[4:8])) + 8
			if n < 12 || n > len(raw) {
				panic("truncated lesson art in " + f.Name())
			}
			item := raw[:n:n]
			index[fmt.Sprintf("%x", sha256.Sum256(item))] = item
			raw = raw[n:]
		}
	}
	return index
}

func newArtHandler() fiber.Handler {
	index := lessonArtIndex()
	return func(c *fiber.Ctx) error {
		data, found := index[c.Params("digest")]
		if !found {
			return c.SendStatus(fiber.StatusNotFound)
		}
		c.Set("Content-Type", "image/webp")
		c.Set("Cache-Control", "public, max-age=31536000, immutable")
		return c.Send(data)
	}
}
