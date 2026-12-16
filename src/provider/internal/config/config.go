// Package config 提供集中化环境变量配置。
package config

import (
	"os"

	"github.com/quanttide/quanttide-auth-toolkit/packages/go/pkg/identity"
)

// Config 是服务端全部配置。
type Config struct {
	ListenAddr string // 监听地址，默认 ":8080"
	DataDir    string // 数据目录，默认 "./data"
	Store      string // 存储后端：oss | local | memory（默认 memory，测试/开发）
	// APIBaseURL 是 API 网关基址（QTCLOUD_API_BASE_URL），派生写入面鉴权上游
	// qtcloud-auth：<base>/qtcloud-auth。
	APIBaseURL string
	// OSS 配置（Store=oss 时必填，QTCLOUD_OSS_* 前缀，对齐 qtcloud-crowd）
	OSSEndpoint        string // 如 oss-cn-hangzhou.aliyuncs.com
	OSSBucket          string // 课程数据桶
	OSSAccessKeyID     string
	OSSAccessKeySecret string
	// LLM 配置（计划组装用，OpenAI 兼容 /chat/completions）
	LLMAPIKey  string // LLM_API_KEY，缺省回退 DEEPSEEK_API_KEY
	LLMBaseURL string // LLM_BASE_URL，默认 https://api.deepseek.com/v1
	LLMModel   string // LLM_MODEL，默认 deepseek-chat
}

// AuthBase 是身份云上游基址（qtcloud-auth，写入面鉴权用）。
func (c *Config) AuthBase() string { return identity.AuthBaseURL(c.APIBaseURL) }

// Load 从环境变量加载配置，缺失时使用默认值。
func Load() *Config {
	return &Config{
		ListenAddr:         getEnv("LISTEN_ADDR", ":8080"),
		DataDir:            getEnv("DATA_DIR", "./data"),
		Store:              getEnv("QTCLOUD_COURSE_STORE", "memory"),
		APIBaseURL:         getEnv("QTCLOUD_API_BASE_URL", "https://api.quanttide.com"),
		OSSEndpoint:        os.Getenv("QTCLOUD_OSS_ENDPOINT"),
		OSSBucket:          os.Getenv("QTCLOUD_OSS_BUCKET"),
		OSSAccessKeyID:     os.Getenv("QTCLOUD_OSS_ACCESS_KEY_ID"),
		OSSAccessKeySecret: os.Getenv("QTCLOUD_OSS_ACCESS_KEY_SECRET"),
		LLMAPIKey:          firstEnv("LLM_API_KEY", "DEEPSEEK_API_KEY"),
		LLMBaseURL:         getEnv("LLM_BASE_URL", "https://api.deepseek.com/v1"),
		LLMModel:           getEnv("LLM_MODEL", "deepseek-chat"),
	}
}

func getEnv(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}

func firstEnv(keys ...string) string {
	for _, key := range keys {
		if v := os.Getenv(key); v != "" {
			return v
		}
	}
	return ""
}
