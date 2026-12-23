# Level 学年

学年字典：课程层级的取值与顺序由后台维护，不再写死在代码里。`Course.level` 存字典项 `key`。

初始字典：`大一 → 大二 → 大三 → 大四 → 研一 → 研二`（`sortOrder` 1–6）。

## 接口

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/levels` | 全部字典项，按 `sortOrder` 升序（含停用项） |
| GET | `/levels/{id}` | 单个字典项（`id` 即 `key`） |
| POST | `/levels` | 新建字典项（admin） |
| PUT | `/levels/{id}` | 更新字典项（admin） |
| DELETE | `/levels/{id}` | 删除字典项（admin） |

写入面与其它资源一致：需 `Authorization: Bearer <token>` 且身份账号为管理员；响应带表快照 `ETag`，PUT 可带 `If-Match`（不一致回 412）。

## 字典项

```json
{
  "id": "研一",
  "key": "研一",
  "label": "研究生一年级",
  "sortOrder": 5,
  "enabled": true
}
```

| 字段 | 说明 |
|------|------|
| `key` | 字典键，唯一且创建后不可改；`id` 与它同值 |
| `label` | 展示文案（可选；缺省时展示 `key`） |
| `sortOrder` | 排序号，升序；新建缺省排末尾 |
| `enabled` | 是否启用，缺省 `true` |

## 护栏

- `key` 唯一且不可改（PUT 改 `key` 回 400）；
- 被课程引用的字典项不能删除或停用，拒绝回 409 并返回引用课程：`{"error":"level is referenced by courses","courses":["cour-1"]}`；
- `Course.level` 写入校验：非空值必须命中启用中的字典项（未知回 400 `level not in dictionary`，停用回 400 `level is disabled`）；空值表示未指定学年。
