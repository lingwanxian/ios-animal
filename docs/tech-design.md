# 技术方案设计（详细版）

## 1. 技术方案总览

### 1.1 架构形态
采用前后端分离：

1. iOS 客户端：页面、交互、状态管理、媒体采集与上传、通知权限与提醒展示。
2. Java 后端：账号鉴权、业务接口、任务调度、数据存储、媒体元数据管理。
3. 数据存储：
   - MySQL：结构化业务数据、Token、幂等记录、提醒任务。
   - 对象存储：图片文件（会话图文中的照片）。
4. 无 Redis：所有状态一致性能力由 MySQL + 应用内机制承担。

### 1.2 后端实现风格
MVP 阶段使用单体模块化，模块清晰隔离，后续可按模块拆分服务。

## 2. 前端（iOS）技术设计

### 2.1 前端分层
建议三层：

1. `Presentation`：SwiftUI 页面 + ViewModel。
2. `Domain`：UseCase（业务编排）。
3. `Data`：Repository + API Client + Local Store。

### 2.2 页面与模块
对应需求中的页面：

1. 登录：微信登录。
2. 动物选择：左右滑动选择动物并确认。
3. 主页面：中心展示当前动物，底部三大入口。
4. 日程时间轴：竖线流水式 + 缩放（day/month/year）。
5. 纪念日列表与详情：倒计时 + 准备箱。
6. 趣味入口：Color Walk / 动物取名。
7. Color Walk 会话页：转盘选色 + 多组图文记录。
8. 动物取名会话页：多组图文记录。
9. 会话详情页：浏览、编辑、删除记录。

### 2.3 状态管理约定
每个页面统一状态：

- `idle`
- `loading`
- `success`
- `empty`
- `error`

写操作策略：

1. 本地乐观更新（提升响应速度）。
2. 接口失败回滚。
3. 失败信息可重试。

### 2.4 时间轴（核心）

#### 缩放级别
`TimelineScale = day | month | year`（默认 `day`）。

#### 展示规则
1. `day`：按小时/时间点展示任务卡片（可直接新增/编辑）。
2. `month`：按天聚合展示任务摘要，保留竖线流水视觉逻辑。
3. `year`：按月聚合展示关键任务摘要，点击月份下钻到 `month`。

#### 统一交互
切换日期、切换 scale 后，始终使用同一“竖线流水式”组件族，保证用户认知一致。

### 2.5 本地数据策略
1. 列表页先读本地缓存，再异步刷新服务器数据。
2. 编辑页支持草稿（避免中断导致数据丢失）。
3. 图文上传采用本地占位，上传成功后回填远程 URL。

## 3. 后端（Java）技术设计

### 3.1 技术栈
1. Java 21。
2. Spring Boot 3.x。
3. MySQL 8.x。
4. ORM：MyBatis-Plus（或 JPA，推荐 MyBatis-Plus）。
5. 对象存储 SDK（OSS/COS/S3 三选一）。
6. OpenAPI（接口文档）。

### 3.2 模块拆分
1. `auth`：微信登录、token 签发/刷新/登出。
2. `user`：用户资料、首次引导状态。
3. `animal`：动物字典、用户选动物。
4. `schedule`：任务 CRUD、完成状态、时间轴查询、提醒配置。
5. `anniversary`：纪念日 CRUD、倒计时计算。
6. `anniversary_prep`：准备箱 CRUD、完成状态。
7. `fun`：Color Walk / 动物取名会话与记录。
8. `media`：上传凭证、上传确认、媒体绑定。
9. `notify`：提醒任务生成、执行、状态更新。
10. `common`：统一响应、异常码、幂等、审计字段。

### 3.3 鉴权与会话（无 Redis 方案）
1. 登录成功返回 `accessToken + refreshToken`。
2. `accessToken`：短时有效，JWT。
3. `refreshToken`：存 MySQL 表，可主动失效（登出、踢出）。
4. 刷新流程：校验 refreshToken 状态后颁发新 accessToken。

## 4. 数据模型设计（核心表）

1. `t_user`
   - 用户主键、微信 openid/unionid、昵称、头像、状态、创建更新时间。
2. `t_animal_catalog`
   - 动物编码、名称、图片、描述、排序、启用状态。
3. `t_user_animal`
   - user_id、animal_id、is_current、selected_at。
4. `t_schedule_task`
   - user_id、title、note、start_time、end_time、is_all_day、is_completed、timezone、created_at、updated_at。
5. `t_schedule_reminder`
   - task_id、remind_type、remind_offset_min、remind_at、status。
6. `t_anniversary`
   - user_id、name、target_date、type、note、remind_rule、created_at、updated_at。
7. `t_anniversary_prep_item`
   - anniversary_id、user_id、title、content、status、updated_at。
8. `t_fun_session`
   - user_id、mode(`color_walk`/`animal_naming`)、theme_color、session_date、status。
9. `t_fun_record`
   - session_id、user_id、record_title、record_text、record_time。
10. `t_media_asset`
   - user_id、biz_type、biz_id、file_key、file_url、mime_type、size、status。
11. `t_notify_job`
   - user_id、biz_type、biz_id、trigger_at、status、retry_count、last_error。
12. `t_idempotency_record`
   - idempotency_key、api_path、user_id、request_hash、response_snapshot、expired_at、status。

## 5. 接口设计（/api/v1）

### 5.1 认证
1. `POST /auth/wechat/login`
2. `POST /auth/refresh`
3. `POST /auth/logout`

### 5.2 动物
1. `GET /animals`
2. `POST /animals/select`
3. `GET /animals/current`

### 5.3 日程
1. `POST /schedule/tasks`
2. `PUT /schedule/tasks/{id}`
3. `DELETE /schedule/tasks/{id}`
4. `PATCH /schedule/tasks/{id}/complete`
5. `GET /schedule/timeline?date=YYYY-MM-DD&scale=day|month|year&timezone=Asia/Shanghai`

### 5.4 纪念日与准备箱
1. `POST /anniversaries`
2. `PUT /anniversaries/{id}`
3. `DELETE /anniversaries/{id}`
4. `GET /anniversaries`
5. `GET /anniversaries/{id}`
6. `POST /anniversaries/{id}/prep-items`
7. `PUT /prep-items/{id}`
8. `DELETE /prep-items/{id}`
9. `PATCH /prep-items/{id}/status`
10. `GET /anniversaries/{id}/prep-items`

### 5.5 趣味会话与记录
1. `POST /fun/sessions`
2. `GET /fun/sessions`
3. `GET /fun/sessions/{id}`
4. `POST /fun/sessions/{id}/records`
5. `PUT /fun/records/{id}`
6. `DELETE /fun/records/{id}`

### 5.6 媒体
媒体是图片资源管理能力，不是独立用户页面，服务于 Color Walk 与动物取名的图文上传：

1. `POST /media/upload-ticket`：获取图片上传凭证。
2. `POST /media/confirm`：上传完成后确认并绑定业务记录。
3. `DELETE /media/{id}`：删除资源或做失效标记。

## 6. 关键契约与约束
1. 写接口统一要求请求头：`Idempotency-Key`。
2. 统一响应结构：`code`、`message`、`data`、`requestId`。
3. `fun session mode` 仅允许：`color_walk`、`animal_naming`。
4. `color_walk` 创建会话时 `themeColor` 必填；`animal_naming` 不传该字段。
5. 时间字段统一 ISO8601，带时区偏移。

## 7. 核心业务流程（前后端协作）

### 7.1 登录与首登分流
1. iOS 获取微信 code，调用 `wechat/login`。
2. 后端创建/查询用户并返回 token + `needSelectAnimal`。
3. `needSelectAnimal=true` 时，iOS 强制进入选动物页。
4. 选择后调用 `/animals/select`，进入主页面。

### 7.2 日程时间轴
1. iOS 根据当前日期和 scale 拉取 timeline。
2. 后端按 scale 返回不同粒度数据：
   - day：任务明细。
   - month：按天聚合。
   - year：按月聚合。
3. iOS 保持统一竖线流水渲染，支持下钻与回退。

### 7.3 纪念日与准备箱
1. 列表接口返回倒计时展示字段（剩余/当天/已过）。
2. 详情接口聚合准备箱摘要。
3. 准备箱条目独立 CRUD，按纪念日隔离。

### 7.4 Color Walk
1. 创建会话（带选中色）。
2. 逐条新增图文记录。
3. 图片先上传后绑定 record（或先占位后 confirm）。

### 7.5 动物取名
1. 直接创建 `animal_naming` 会话。
2. 逐条上传图文记录并可编辑删除。

## 8. 开发实施拆分（前后端并行）
1. 阶段1：认证、动物选择、主页面初始化。
2. 阶段2：日程（含 day/month/year 时间轴数据接口）。
3. 阶段3：纪念日与准备箱。
4. 阶段4：趣味会话 + 媒体上传绑定。
5. 阶段5：提醒任务调度（基于 MySQL 任务表）。
