package handler

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/quanttide/quanttide-auth-toolkit/packages/go/pkg/identity"
)

func TestRequireAdminAuthErrors(t *testing.T) {
	cases := []struct {
		name           string
		authorization  string
		upstreamStatus int
		upstreamBody   string
		wantStatus     int
		wantError      string
		wantChallenge  string
	}{
		{"没带令牌", "", http.StatusOK, `{"sub":"u1","role":"admin"}`, http.StatusUnauthorized, "authorization_required", identity.ChallengeNoCredentials},
		{"已撤销", "Bearer revoked", http.StatusUnauthorized, `{"error":"token_revoked"}`, http.StatusUnauthorized, "token_revoked", identity.ChallengeRevoked},
		{"已过期", "Bearer expired", http.StatusUnauthorized, `{"error":"token_expired"}`, http.StatusUnauthorized, "token_expired", identity.ChallengeExpired},
		{"无效", "Bearer bad", http.StatusUnauthorized, `{"error":"invalid_token"}`, http.StatusUnauthorized, "authorization_required", identity.ChallengeInvalidToken},
		{"上游挂", "Bearer any", http.StatusInternalServerError, `boom`, http.StatusBadGateway, "auth_upstream_unavailable", ""},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
				w.WriteHeader(tc.upstreamStatus)
				_, _ = w.Write([]byte(tc.upstreamBody))
			}))
			t.Cleanup(upstream.Close)

			h := RequireAdmin(identity.New(upstream.URL), func(w http.ResponseWriter, _ *http.Request) {
				w.WriteHeader(http.StatusOK)
			})
			req := httptest.NewRequest(http.MethodGet, "/", nil)
			if tc.authorization != "" {
				req.Header.Set("Authorization", tc.authorization)
			}
			rec := httptest.NewRecorder()
			h(rec, req)

			if rec.Code != tc.wantStatus {
				t.Fatalf("status = %d, want %d: %s", rec.Code, tc.wantStatus, rec.Body.String())
			}
			var body map[string]string
			if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
				t.Fatal(err)
			}
			if body["error"] != tc.wantError {
				t.Fatalf("error = %q, want %q", body["error"], tc.wantError)
			}
			if got := rec.Header().Get("WWW-Authenticate"); got != tc.wantChallenge {
				t.Fatalf("WWW-Authenticate = %q, want %q", got, tc.wantChallenge)
			}
		})
	}
}

func TestRequireAdminRejectsNonAdmin(t *testing.T) {
	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		_, _ = w.Write([]byte(`{"sub":"u1","role":"user"}`))
	}))
	t.Cleanup(upstream.Close)

	h := RequireAdmin(identity.New(upstream.URL), func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusOK)
	})
	req := httptest.NewRequest(http.MethodGet, "/", nil)
	req.Header.Set("Authorization", "Bearer any")
	rec := httptest.NewRecorder()
	h(rec, req)

	if rec.Code != http.StatusForbidden {
		t.Fatalf("status = %d, want 403", rec.Code)
	}
	if !strings.Contains(rec.Body.String(), "admin required") {
		t.Fatalf("body = %s", rec.Body.String())
	}
}
