package service

import (
	"context"
	"testing"
)

func TestMembershipChat(t *testing.T) {
	s := NewCoachService(nil, KayaCoachConfig{}, nil)
	slot := func(thinking bool) (func(int), error) {
		_, _, commit, _, err := s.acquireUserSlot(context.Background(), "learner", "turn", thinking)
		return commit, err
	}
	if _, err := slot(false); err == nil {
		t.Fatal("free account accepted")
	}
	// In-memory fixture: replace the default lookup for a pool-less service.
	s.tiers["free"] = s.tiers["plus"]
	if _, err := slot(true); err == nil {
		t.Fatal("Plus accepted Thinking")
	}
	for i := 0; i < 50; i++ {
		commit, err := slot(false)
		if err != nil {
			t.Fatal(i, err)
		}
		if _, err := slot(false); err == nil {
			t.Fatal("accepted a second pending message")
		}
		commit(4000)
	}
	if _, err := slot(false); err == nil {
		t.Fatal("accepted message 51")
	}
	s.tiers["free"] = s.tiers["pro"]
	for i := 0; i < 200; i++ {
		commit, err := slot(true)
		if err != nil {
			t.Fatal(i, err)
		}
		commit(4000)
	}
}
