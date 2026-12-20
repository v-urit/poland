package http

import (
	"bytes"
	"io"
	"net/http/httptest"
	"testing"

	"github.com/gofiber/fiber/v2"
)

func TestLessonArt(t *testing.T) {
	index := lessonArtIndex()
	if len(index) != 1298 {
		t.Fatalf("unexpected artwork count %d", len(index))
	}
	app := fiber.New()
	app.Get("/art/v1/:digest", newArtHandler())
	for key, asset := range index {
		res, err := app.Test(httptest.NewRequest("GET", "/art/v1/"+key, nil))
		if err != nil {
			t.Fatal(err)
		}
		body, err := io.ReadAll(res.Body)
		res.Body.Close()
		if err != nil || !bytes.Equal(body, asset) || res.Header.Get("Content-Type") != "image/webp" {
			t.Fatal("wrong asset", key)
		}
		break
	}
	res, err := app.Test(httptest.NewRequest("GET", "/art/v1/unknown", nil))
	if err != nil || res.StatusCode != 404 {
		t.Fatal("unknown image should return 404")
	}
	res.Body.Close()
}
