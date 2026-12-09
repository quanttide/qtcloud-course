package store

import (
	"bytes"
	"context"
	"io"
	"os"
	"path/filepath"
	"strings"

	"github.com/aliyun/aliyun-oss-go-sdk/oss"
)

// OSSConfig 是阿里云 OSS 连接配置（环境变量注入，QTCLOUD_OSS_* 前缀）。
type OSSConfig struct {
	Endpoint        string // 如 oss-cn-hangzhou.aliyuncs.com（不带 https://）
	Bucket          string // 后台私有桶（课程数据）
	AccessKeyID     string
	AccessKeySecret string
}

// OSS 是阿里云 OSS 实现，使用官方 SDK（对齐 qtcloud-crowd provider）。
type OSS struct {
	bucket *oss.Bucket
}

// NewOSS 创建 OSS 存储。
func NewOSS(cfg OSSConfig) (*OSS, error) {
	// 标准化 endpoint（去掉 https:// 前缀）
	endpoint := cfg.Endpoint
	endpoint = strings.TrimPrefix(endpoint, "https://")
	endpoint = strings.TrimPrefix(endpoint, "http://")

	client, err := oss.New(endpoint, cfg.AccessKeyID, cfg.AccessKeySecret)
	if err != nil {
		return nil, err
	}

	bucket, err := client.Bucket(cfg.Bucket)
	if err != nil {
		return nil, err
	}

	return &OSS{bucket: bucket}, nil
}

// Get 读取对象；对象不存在（404）时返回 ErrNotFound。
func (s *OSS) Get(_ context.Context, key string) ([]byte, error) {
	body, err := s.bucket.GetObject(key)
	if err != nil {
		if ossErr, ok := err.(oss.ServiceError); ok && ossErr.StatusCode == 404 {
			return nil, ErrNotFound
		}
		return nil, err
	}
	defer body.Close()
	return io.ReadAll(body)
}

// Put 写入对象（覆盖语义）。
func (s *OSS) Put(_ context.Context, key string, data []byte) error {
	return s.bucket.PutObject(key, bytes.NewReader(data))
}

// DownloadPrefix 把前缀下的全部对象下载到 dst 目录（保留前缀之后的相对路径），返回文件数。
// 素材源（如 source/vibe-coding）存在数据桶里，seed 用它把源落到本地再读——仓里不留副本。
func (s *OSS) DownloadPrefix(prefix, dst string) (int, error) {
	prefix = strings.TrimPrefix(prefix, "/")

	var keys []string
	marker := ""
	for {
		listed, err := s.bucket.ListObjects(oss.Prefix(prefix), oss.Marker(marker))
		if err != nil {
			return 0, err
		}
		for _, obj := range listed.Objects {
			if strings.HasSuffix(obj.Key, "/") || obj.Key == prefix {
				continue // 目录占位与前缀自身不是文件
			}
			keys = append(keys, obj.Key)
		}
		if !listed.IsTruncated {
			break
		}
		marker = listed.NextMarker
	}

	n := 0
	for _, key := range keys {
		rel := strings.TrimPrefix(strings.TrimPrefix(key, prefix), "/")
		if rel == "" {
			continue
		}
		target := filepath.Join(dst, filepath.FromSlash(rel))
		if err := os.MkdirAll(filepath.Dir(target), 0o755); err != nil {
			return 0, err
		}
		body, err := s.bucket.GetObject(key)
		if err != nil {
			return 0, err
		}
		data, err := io.ReadAll(body)
		body.Close()
		if err != nil {
			return 0, err
		}
		if err := os.WriteFile(target, data, 0o644); err != nil {
			return 0, err
		}
		n++
	}
	return n, nil
}
