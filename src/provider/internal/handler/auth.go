package handler

import (
	"errors"
	"net/http"

	"github.com/quanttide/quanttide-auth-toolkit/packages/go/pkg/identity"
)

// RequireAdmin 是写入面守卫：凭据经 qtcloud-auth /userinfo 核对，role=admin 才放行。
// 与 qtclass provider 同一失败口径：已撤销/已过期给专门错误码，其余无效凭据
// 401 authorization required，身份云故障 502 且不放行（不自行放行）。
func RequireAdmin(auth *identity.Client, next http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		user, err := auth.UserInfo(r.Context(), r.Header.Get("Authorization"))
		if err != nil {
			writeAuthError(w, err)
			return
		}
		if user.Role != "admin" {
			writeJSON(w, http.StatusForbidden, map[string]string{"error": "admin required"})
			return
		}
		next(w, r)
	}
}

func writeAuthError(w http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, identity.ErrTokenRevoked):
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "token_revoked"})
	case errors.Is(err, identity.ErrTokenExpired):
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "token_expired"})
	case errors.Is(err, identity.ErrUnauthorized):
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "authorization required"})
	default:
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "auth upstream unavailable"})
	}
}
