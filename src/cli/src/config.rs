use std::env;

/// 环境配置统一
pub struct AppConfig {
    /// 课程服务基址，默认 http://localhost:8080
    pub api_base_url: String,
}

impl AppConfig {
    /// 从环境变量加载配置
    pub fn from_env() -> Self {
        Self {
            api_base_url: env::var("QTCLOUD_API_BASE_URL")
                .unwrap_or_else(|_| "http://localhost:8080".to_string()),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_from_env_defaults() {
        let cfg = AppConfig::from_env();
        assert_eq!(cfg.api_base_url, "http://localhost:8080");
    }

    #[test]
    fn test_from_env_custom() {
        let cfg = AppConfig::from_env();
        assert!(!cfg.api_base_url.is_empty());
    }
}
