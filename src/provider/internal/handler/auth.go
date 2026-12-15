package handler

import (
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

// writeAuthError 是本服务对外的失败口径：状态码、错误码与挑战头都归 toolkit，
// 响应体保持本服务的一层形状 {"error":"<code>"}。
func writeAuthError(w http.ResponseWriter, err error) {
	status, code, _ := identity.HTTPError(err)
	if challenge := identity.WWWAuthenticate(err); challenge != "" {
		w.Header().Set("WWW-Authenticate", challenge)
	}
	writeJSON(w, status, map[string]string{"error": code})
}
