# RuoYi-Vue 接口测试文档（Apifox）

> 版本：RuoYi 3.9.2（SpringBoot2 分支）
> 服务端口：**8081**，context-path：`/`
> 整理模块：登录、用户管理、角色管理、菜单管理、部门管理、字典管理

---

## 一、通用说明（Apifox 环境配置）

### 1. 环境变量

在 Apifox「环境管理」中新建环境，配置：

| 变量 | 初始值 |
|---|---|
| `baseUrl` | `http://localhost:8081` |
| `token` | （先留空，登录后自动写入） |

### 2. 全局请求头（鉴权）

除登录、验证码等白名单接口外，所有接口都需要在 Header 中携带 token：

```
Authorization: Bearer {{token}}
```

可在 Apifox 环境的「全局参数 → Header」里统一配置，或在「项目设置 → 鉴权」里配置 Bearer Token = `{{token}}`。

### 3. 自动保存 token

登录接口返回体为 `{"code":200,"token":"xxx"}`，在登录接口的「后置操作 → 提取变量」中：

- 从 JSON 提取 `$.token`，写入环境变量 `token`。

### 4. 验证码说明

登录默认开启图形验证码（数学运算）。两种测试方式：

- **方式一（推荐，方便测试）**：在数据库 `sys_config` 表把 `sys.account.captchaEnabled` 设为 `false`（或系统管理→参数设置中关闭），登录时 `code`/`uuid` 传空字符串即可。
- **方式二（完整流程）**：先调 `GET /captchaImage` 拿 `uuid` 和 `img`（base64 图片，数学计算题算出答案），再带着答案调 `/login`。验证码 2 分钟有效、用后即焚。

### 5. 权限说明

业务接口都有 `@PreAuthorize("@ss.hasPermi('xxx')")` 权限校验。测试时建议直接用 **admin / admin123**（超级管理员跳过权限校验），否则会返回 `{"code":403,"msg":"没有权限，请联系管理员授权"}`。

### 6. 统一返回结构

普通操作（`AjaxResult`，本质是 Map）：

```json
{ "code": 200, "msg": "操作成功" }
```

分页列表（`TableDataInfo`）：

```json
{
  "code": 200,
  "msg": "查询成功",
  "rows": [ /* 数据列表 */ ],
  "total": 100
}
```

通用状态码：`200` 成功、`401` 未认证、`403` 无权限、`500` 业务/系统异常。

分页接口统一的 Query 参数：`pageNum`（页码，从1开始）、`pageSize`（每页条数）、`orderByColumn`（排序字段）、`isAsc`（asc/desc）。

---

## 二、登录模块

| # | 功能 | 方法 | 路径 | 鉴权 |
|---|---|---|---|---|
| 2.1 | 获取验证码 | GET | `/captchaImage` | 否 |
| 2.2 | 登录 | POST | `/login` | 否 |
| 2.3 | 获取当前用户信息 | GET | `/getInfo` | 是 |
| 2.4 | 获取路由信息 | GET | `/getRouters` | 是 |
| 2.5 | 退出登录 | POST | `/logout` | 是 |
| 2.6 | 用户注册（可选） | POST | `/register` | 否 |

### 2.1 获取验证码

- `GET {{baseUrl}}/captchaImage`
- 无请求参数
- 返回：

```json
{
  "code": 200,
  "captchaEnabled": true,
  "uuid": "d2e4f6a8b0c1439...",
  "img": "/9j/4AAQSkZJRgAB..." 
}
```

`img` 为 base64 编码的 jpg（math 类型显示如 `1+2=?`，答案即为 code）。

### 2.2 登录

- `POST {{baseUrl}}/login`
- Header：`Content-Type: application/json`
- Body（raw JSON）：

```json
{
  "username": "admin",
  "password": "admin123",
  "code": "3",
  "uuid": "d2e4f6a8b0c1439..."
}
```

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| username | string | 是 | 用户名 |
| password | string | 是 | 明文密码（服务端 BCrypt 校验） |
| code | string | 开启验证码时必填 | 验证码答案 |
| uuid | string | 开启验证码时必填 | `/captchaImage` 返回的 uuid |

- 关闭验证码时：`"code": ""`, `"uuid": ""`
- 成功返回（提取 `$.token` 到环境变量）：

```json
{ "code": 200, "msg": "操作成功", "token": "eyJhbGciOiJIUzUxMiJ9..." }
```

### 2.3 获取当前用户信息

- `GET {{baseUrl}}/getInfo`
- 无请求体；返回当前登录用户 `user`、角色集合 `roles`、权限标识集合 `permissions` 等。

### 2.4 获取路由信息

- `GET {{baseUrl}}/getRouters`
- 返回前端动态路由树。

### 2.5 退出登录

- `POST {{baseUrl}}/logout`
- 无请求体；服务端删除 Redis 中的登录态。

### 2.6 用户注册（如开启）

- `POST {{baseUrl}}/register`
- Body：

```json
{
  "username": "testuser",
  "password": "test123456",
  "code": "3",
  "uuid": "d2e4f6a8b0c1439..."
}
```

---

## 三、用户管理

基础路径：`{{baseUrl}}/system/user`

| # | 功能 | 方法 | 路径 | 鉴权权限标识 |
|---|---|---|---|---|
| 3.1 | 用户列表（分页） | GET | `/system/user/list` | `system:user:list` |
| 3.2 | 用户详情 | GET | `/system/user/{userId}` | `system:user:query` |
| 3.3 | 新增用户 | POST | `/system/user` | `system:user:add` |
| 3.4 | 修改用户 | PUT | `/system/user` | `system:user:edit` |
| 3.5 | 删除用户 | DELETE | `/system/user/{userIds}` | `system:user:remove` |
| 3.6 | 重置密码 | PUT | `/system/user/resetPwd` | `system:user:resetPwd` |
| 3.7 | 修改状态 | PUT | `/system/user/changeStatus` | `system:user:edit` |
| 3.8 | 查询用户已授权角色 | GET | `/system/user/authRole/{userId}` | `system:user:query` |
| 3.9 | 用户授权角色 | PUT | `/system/user/authRole` | `system:user:edit` |
| 3.10 | 获取部门树 | GET | `/system/user/deptTree` | `system:user:list` |
| 3.11 | 导出用户 | POST | `/system/user/export` | `system:user:export` |

### 3.1 用户列表

- `GET {{baseUrl}}/system/user/list`
- Query 参数（均非必填，可组合筛选）：

| 参数 | 示例 | 说明 |
|---|---|---|
| pageNum | 1 | 页码 |
| pageSize | 10 | 每页条数 |
| userName | admin | 登录账号模糊查询 |
| phonenumber | 15888888888 | 手机号 |
| status | 0 | 账号状态 0正常 1停用 |
| deptId | 100 | 部门 ID |
| params[beginTime] | 2026-01-01 | 创建时间起（也可用 beginTime） |
| params[endTime] | 2026-12-31 | 创建时间止 |

示例：`GET {{baseUrl}}/system/user/list?pageNum=1&pageSize=10&status=0`

### 3.2 用户详情

- `GET {{baseUrl}}/system/user/2`
- 返回 `data`（用户对象）、`roleIds`、`postIds`、`roles`、`posts`。
- 不带 id 调 `GET /system/user/` 返回全部角色、岗位下拉数据。

### 3.3 新增用户

- `POST {{baseUrl}}/system/user`
- Body：

```json
{
  "deptId": 103,
  "userName": "test01",
  "nickName": "测试用户",
  "password": "test123456",
  "phonenumber": "15888888888",
  "email": "test01@qq.com",
  "sex": "0",
  "status": "0",
  "roleIds": [2],
  "postIds": [1],
  "remark": "接口测试新增用户"
}
```

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| deptId | number | 是 | 部门 ID |
| userName | string | 是 | 登录账号，唯一，≤30 字符 |
| nickName | string | 是 | 用户昵称，≤30 字符 |
| password | string | 是 | 初始密码（5~20 位） |
| phonenumber | string | 否 | 手机号，≤11 位，唯一 |
| email | string | 否 | 邮箱，≤50 字符，唯一 |
| sex | string | 否 | 0男 1女 2未知 |
| status | string | 否 | 0正常 1停用 |
| roleIds | number[] | 否 | 角色 ID 数组 |
| postIds | number[] | 否 | 岗位 ID 数组 |
| remark | string | 否 | 备注 |

### 3.4 修改用户

- `PUT {{baseUrl}}/system/user`
- Body（在新增结构基础上必带 `userId`，**password 不会被更新**，改密码走重置接口；超级管理员不可被改权限）：

```json
{
  "userId": 2,
  "deptId": 103,
  "userName": "test01",
  "nickName": "测试用户-改",
  "phonenumber": "15888888888",
  "email": "test01@qq.com",
  "sex": "1",
  "status": "0",
  "roleIds": [2],
  "postIds": [1],
  "remark": "修改后的备注"
}
```

### 3.5 删除用户

- `DELETE {{baseUrl}}/system/user/{userIds}`
- 路径支持单个或多个（逗号分隔），**不能删除当前登录用户**。

```
DELETE {{baseUrl}}/system/user/2
DELETE {{baseUrl}}/system/user/2,3,4
```

### 3.6 重置密码

- `PUT {{baseUrl}}/system/user/resetPwd`
- Body：

```json
{ "userId": 2, "password": "newpass123" }
```

### 3.7 修改用户状态（启用/停用）

- `PUT {{baseUrl}}/system/user/changeStatus`
- Body：

```json
{ "userId": 2, "status": "1" }
```

### 3.8 查询用户已授权角色

- `GET {{baseUrl}}/system/user/authRole/2`
- 返回 `user` 和 `roles`（带 `flag` 标识是否已分配）。

### 3.9 用户授权角色

- `PUT {{baseUrl}}/system/user/authRole`
- **注意：参数走 Query（或 form 表单），不是 JSON Body**：

```
PUT {{baseUrl}}/system/user/authRole?userId=2&roleIds=2&roleIds=3
```

### 3.10 获取部门树

- `GET {{baseUrl}}/system/user/deptTree`

### 3.11 导出用户

- `POST {{baseUrl}}/system/user/export`（Query 筛选条件同列表）
- 返回 Excel 文件流，Apifox 中会自动下载为 .xlsx。

---

## 四、角色管理

基础路径：`{{baseUrl}}/system/role`

| # | 功能 | 方法 | 路径 | 鉴权权限标识 |
|---|---|---|---|---|
| 4.1 | 角色列表（分页） | GET | `/system/role/list` | `system:role:list` |
| 4.2 | 角色详情 | GET | `/system/role/{roleId}` | `system:role:query` |
| 4.3 | 新增角色 | POST | `/system/role` | `system:role:add` |
| 4.4 | 修改角色 | PUT | `/system/role` | `system:role:edit` |
| 4.5 | 修改数据权限 | PUT | `/system/role/dataScope` | `system:role:edit` |
| 4.6 | 修改状态 | PUT | `/system/role/changeStatus` | `system:role:edit` |
| 4.7 | 删除角色 | DELETE | `/system/role/{roleIds}` | `system:role:remove` |
| 4.8 | 角色下拉列表 | GET | `/system/role/optionselect` | `system:role:query` |
| 4.9 | 已分配用户列表 | GET | `/system/role/authUser/allocatedList` | `system:role:list` |
| 4.10 | 未分配用户列表 | GET | `/system/role/authUser/unallocatedList` | `system:role:list` |
| 4.11 | 取消单个用户授权 | PUT | `/system/role/authUser/cancel` | `system:role:edit` |
| 4.12 | 批量取消授权 | PUT | `/system/role/authUser/cancelAll` | `system:role:edit` |
| 4.13 | 批量用户授权 | PUT | `/system/role/authUser/selectAll` | `system:role:edit` |
| 4.14 | 角色部门树（数据权限） | GET | `/system/role/deptTree/{roleId}` | `system:role:query` |
| 4.15 | 导出角色 | POST | `/system/role/export` | `system:role:export` |

### 4.1 角色列表

- `GET {{baseUrl}}/system/role/list?pageNum=1&pageSize=10`
- 可选 Query：`roleName`、`roleKey`、`status`。

### 4.2 角色详情

- `GET {{baseUrl}}/system/role/2`

### 4.3 新增角色

- `POST {{baseUrl}}/system/role`
- Body：

```json
{
  "roleName": "测试角色",
  "roleKey": "test:role",
  "roleSort": 10,
  "dataScope": "1",
  "menuCheckStrictly": true,
  "deptCheckStrictly": true,
  "status": "0",
  "menuIds": [1, 100, 101, 1000],
  "remark": "接口测试新增角色"
}
```

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| roleName | string | 是 | 角色名称，唯一，≤30 |
| roleKey | string | 是 | 权限字符，唯一，≤100，如 `system:user` |
| roleSort | number | 是 | 显示顺序 |
| dataScope | string | 否 | 1全部 2自定义 3本部门 4本部门及以下 5仅本人（新增通常传 1 或不传） |
| menuCheckStrictly | boolean | 否 | 菜单树父子是否联动 |
| deptCheckStrictly | boolean | 否 | 部门树父子是否联动 |
| status | string | 否 | 0正常 1停用 |
| menuIds | number[] | 否 | 勾选的菜单/按钮 ID（菜单权限） |
| remark | string | 否 | 备注 |

### 4.4 修改角色

- `PUT {{baseUrl}}/system/role`
- Body（必带 `roleId`，超级管理员角色 roleId=1 不允许操作）：

```json
{
  "roleId": 3,
  "roleName": "测试角色",
  "roleKey": "test:role",
  "roleSort": 10,
  "dataScope": "1",
  "menuCheckStrictly": true,
  "deptCheckStrictly": true,
  "status": "0",
  "menuIds": [1, 100, 101],
  "remark": "修改角色"
}
```

### 4.5 修改数据权限

- `PUT {{baseUrl}}/system/role/dataScope`
- Body（`dataScope=2` 自定义时需传 `deptIds`）：

```json
{
  "roleId": 3,
  "dataScope": "2",
  "deptIds": [100, 101, 102],
  "deptCheckStrictly": true
}
```

### 4.6 修改角色状态

- `PUT {{baseUrl}}/system/role/changeStatus`
- Body：

```json
{ "roleId": 3, "status": "1" }
```

### 4.7 删除角色

- `DELETE {{baseUrl}}/system/role/{roleIds}`，支持逗号分隔批量：

```
DELETE {{baseUrl}}/system/role/3
DELETE {{baseUrl}}/system/role/3,4
```

### 4.8 角色下拉列表

- `GET {{baseUrl}}/system/role/optionselect`

### 4.9 / 4.10 已分配 / 未分配用户列表

```
GET {{baseUrl}}/system/role/authUser/allocatedList?roleId=3&pageNum=1&pageSize=10&userName=
GET {{baseUrl}}/system/role/authUser/unallocatedList?roleId=3&pageNum=1&pageSize=10
```

### 4.11 取消单个用户授权

- `PUT {{baseUrl}}/system/role/authUser/cancel`
- Body（JSON）：

```json
{ "userId": 2, "roleId": 3 }
```

### 4.12 / 4.13 批量取消 / 批量授权

- **参数走 Query，不是 JSON Body**：

```
PUT {{baseUrl}}/system/role/authUser/cancelAll?roleId=3&userIds=2&userIds=4
PUT {{baseUrl}}/system/role/authUser/selectAll?roleId=3&userIds=5&userIds=6
```

### 4.14 角色部门树

- `GET {{baseUrl}}/system/role/deptTree/3`
- 返回 `checkedKeys`（该角色已勾选部门）和 `depts`（部门树）。

### 4.15 导出角色

- `POST {{baseUrl}}/system/role/export`（Query 筛选同列表）

---

## 五、菜单管理

基础路径：`{{baseUrl}}/system/menu`

| # | 功能 | 方法 | 路径 | 鉴权权限标识 |
|---|---|---|---|---|
| 5.1 | 菜单列表 | GET | `/system/menu/list` | `system:menu:list` |
| 5.2 | 菜单详情 | GET | `/system/menu/{menuId}` | `system:menu:query` |
| 5.3 | 菜单下拉树 | GET | `/system/menu/treeselect` | 登录即可 |
| 5.4 | 角色菜单树（回显） | GET | `/system/menu/roleMenuTreeselect/{roleId}` | 登录即可 |
| 5.5 | 新增菜单 | POST | `/system/menu` | `system:menu:add` |
| 5.6 | 修改菜单 | PUT | `/system/menu` | `system:menu:edit` |
| 5.7 | 保存菜单排序 | PUT | `/system/menu/updateSort` | `system:menu:edit` |
| 5.8 | 删除菜单 | DELETE | `/system/menu/{menuId}` | `system:menu:remove` |

> 注意：菜单列表**不分页**，返回的是平铺列表（前端自行构建树）。

### 5.1 菜单列表

- `GET {{baseUrl}}/system/menu/list`
- 可选 Query：`menuName`、`visible`（0显示 1隐藏）、`status`（0正常 1停用）。

### 5.2 菜单详情

- `GET {{baseUrl}}/system/menu/1`

### 5.3 菜单下拉树

- `GET {{baseUrl}}/system/menu/treeselect`

### 5.4 加载对应角色的菜单树

- `GET {{baseUrl}}/system/menu/roleMenuTreeselect/3`
- 返回 `checkedKeys`（角色已选菜单 ID）和 `menus`（菜单树），用于角色分配菜单回显。

### 5.5 新增菜单

- `POST {{baseUrl}}/system/menu`
- Body（以「菜单 C」为例）：

```json
{
  "parentId": 0,
  "menuType": "C",
  "menuName": "测试菜单",
  "orderNum": 10,
  "path": "test",
  "component": "system/test/index",
  "query": "",
  "routeName": "Test",
  "isFrame": "1",
  "isCache": "0",
  "visible": "0",
  "status": "0",
  "perms": "system:test:list",
  "icon": "tool"
}
```

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| parentId | number | 是 | 父菜单 ID，顶级为 0 |
| menuName | string | 是 | 菜单名称，≤50 |
| orderNum | number | 是 | 显示顺序 |
| menuType | string | 是 | M目录 C菜单 F按钮 |
| path | string | 否 | 路由地址（外链时必须 http(s):// 开头） |
| component | string | 否 | 前端组件路径，如 `system/user/index` |
| query | string | 否 | 路由参数 |
| routeName | string | 否 | 路由名称（Vue3 需唯一） |
| isFrame | string | 否 | 是否外链 0是 1否 |
| isCache | string | 否 | 是否缓存 0缓存 1不缓存 |
| visible | string | 否 | 0显示 1隐藏 |
| status | string | 否 | 0正常 1停用 |
| perms | string | 否 | 权限标识，如 `system:user:add`（按钮类型必填） |
| icon | string | 否 | 菜单图标 |

按钮（F）示例：

```json
{
  "parentId": 1100,
  "menuType": "F",
  "menuName": "测试新增",
  "orderNum": 1,
  "path": "",
  "perms": "system:test:add",
  "isFrame": "1",
  "isCache": "0",
  "visible": "0",
  "status": "0"
}
```

### 5.6 修改菜单

- `PUT {{baseUrl}}/system/menu`
- Body（必带 `menuId`，`parentId` 不能等于自身）：

```json
{
  "menuId": 2000,
  "parentId": 0,
  "menuType": "C",
  "menuName": "测试菜单改",
  "orderNum": 11,
  "path": "test",
  "component": "system/test/index",
  "query": "",
  "routeName": "Test",
  "isFrame": "1",
  "isCache": "0",
  "visible": "0",
  "status": "0",
  "perms": "system:test:list",
  "icon": "tool"
}
```

### 5.7 保存菜单排序

- `PUT {{baseUrl}}/system/menu/updateSort`
- Body（逗号分隔、顺序一一对应）：

```json
{
  "menuIds": "2000,2001,2002",
  "orderNums": "1,2,3"
}
```

### 5.8 删除菜单

- `DELETE {{baseUrl}}/system/menu/{menuId}`
- 存在子菜单或菜单已分配给角色时不允许删除。

---

## 六、部门管理

基础路径：`{{baseUrl}}/system/dept`

| # | 功能 | 方法 | 路径 | 鉴权权限标识 |
|---|---|---|---|---|
| 6.1 | 部门列表 | GET | `/system/dept/list` | `system:dept:list` |
| 6.2 | 部门列表（排除节点） | GET | `/system/dept/list/exclude/{deptId}` | `system:dept:list` |
| 6.3 | 部门详情 | GET | `/system/dept/{deptId}` | `system:dept:query` |
| 6.4 | 新增部门 | POST | `/system/dept` | `system:dept:add` |
| 6.5 | 修改部门 | PUT | `/system/dept` | `system:dept:edit` |
| 6.6 | 保存部门排序 | PUT | `/system/dept/updateSort` | `system:dept:edit` |
| 6.7 | 删除部门 | DELETE | `/system/dept/{deptId}` | `system:dept:remove` |

> 部门列表同样**不分页**。

### 6.1 部门列表

- `GET {{baseUrl}}/system/dept/list`
- 可选 Query：`deptName`、`status`。

### 6.2 排除某节点的部门列表

- `GET {{baseUrl}}/system/dept/list/exclude/100`
- 修改上级部门时使用（排除自身及其子部门）。

### 6.3 部门详情

- `GET {{baseUrl}}/system/dept/103`

### 6.4 新增部门

- `POST {{baseUrl}}/system/dept`
- Body：

```json
{
  "parentId": 100,
  "deptName": "测试部门",
  "orderNum": 10,
  "leader": "张三",
  "phone": "15888888888",
  "email": "dept@qq.com",
  "status": "0"
}
```

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| parentId | number | 是 | 父部门 ID，顶级为 100（若依默认根部门） |
| deptName | string | 是 | 部门名称，同级唯一，≤30 |
| orderNum | number | 是 | 显示顺序 |
| leader | string | 否 | 负责人 |
| phone | string | 否 | 联系电话 |
| email | string | 否 | 邮箱 |
| status | string | 否 | 0正常 1停用 |

### 6.5 修改部门

- `PUT {{baseUrl}}/system/dept`
- Body（必带 `deptId`，上级不能是自己；有正常子部门时不允许停用）：

```json
{
  "deptId": 200,
  "parentId": 100,
  "deptName": "测试部门改",
  "orderNum": 10,
  "leader": "李四",
  "phone": "15888888888",
  "email": "dept@qq.com",
  "status": "0"
}
```

### 6.6 保存部门排序

- `PUT {{baseUrl}}/system/dept/updateSort`
- Body：

```json
{
  "deptIds": "200,201,202",
  "orderNums": "1,2,3"
}
```

### 6.7 删除部门

- `DELETE {{baseUrl}}/system/dept/{deptId}`
- 存在下级部门或部门下存在用户时不允许删除。

---

## 七、字典管理

分为「字典类型」和「字典数据」两组。

### 7.1 字典类型

基础路径：`{{baseUrl}}/system/dict/type`

| # | 功能 | 方法 | 路径 | 鉴权权限标识 |
|---|---|---|---|---|
| 7.1.1 | 字典类型列表（分页） | GET | `/system/dict/type/list` | `system:dict:list` |
| 7.1.2 | 字典类型详情 | GET | `/system/dict/type/{dictId}` | `system:dict:query` |
| 7.1.3 | 新增字典类型 | POST | `/system/dict/type` | `system:dict:add` |
| 7.1.4 | 修改字典类型 | PUT | `/system/dict/type` | `system:dict:edit` |
| 7.1.5 | 删除字典类型 | DELETE | `/system/dict/type/{dictIds}` | `system:dict:remove` |
| 7.1.6 | 刷新字典缓存 | DELETE | `/system/dict/type/refreshCache` | `system:dict:remove` |
| 7.1.7 | 字典类型下拉 | GET | `/system/dict/type/optionselect` | 登录即可 |
| 7.1.8 | 导出字典类型 | POST | `/system/dict/type/export` | `system:dict:export` |

**7.1.1 列表**

```
GET {{baseUrl}}/system/dict/type/list?pageNum=1&pageSize=10&dictName=&dictType=&status=
```

**7.1.2 详情**

```
GET {{baseUrl}}/system/dict/type/1
```

**7.1.3 新增字典类型**

- `POST {{baseUrl}}/system/dict/type`
- Body：

```json
{
  "dictName": "测试字典",
  "dictType": "test_dict",
  "status": "0",
  "remark": "接口测试字典"
}
```

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| dictName | string | 是 | 字典名称，≤100 |
| dictType | string | 是 | 字典类型，唯一；小写字母开头，只能含小写字母/数字/下划线 |
| status | string | 否 | 0正常 1停用 |
| remark | string | 否 | 备注 |

**7.1.4 修改字典类型**

- `PUT {{baseUrl}}/system/dict/type`
- Body（必带 `dictId`）：

```json
{
  "dictId": 100,
  "dictName": "测试字典改",
  "dictType": "test_dict",
  "status": "0",
  "remark": "修改"
}
```

**7.1.5 删除字典类型**（支持逗号分隔批量，会同时删除其下字典数据）

```
DELETE {{baseUrl}}/system/dict/type/100
DELETE {{baseUrl}}/system/dict/type/100,101
```

**7.1.6 刷新字典缓存**

```
DELETE {{baseUrl}}/system/dict/type/refreshCache
```

**7.1.7 字典类型下拉**

```
GET {{baseUrl}}/system/dict/type/optionselect
```

### 7.2 字典数据

基础路径：`{{baseUrl}}/system/dict/data`

| # | 功能 | 方法 | 路径 | 鉴权权限标识 |
|---|---|---|---|---|
| 7.2.1 | 字典数据列表（分页） | GET | `/system/dict/data/list` | `system:dict:list` |
| 7.2.2 | 字典数据详情 | GET | `/system/dict/data/{dictCode}` | `system:dict:query` |
| 7.2.3 | 按字典类型查数据 | GET | `/system/dict/data/type/{dictType}` | 登录即可 |
| 7.2.4 | 新增字典数据 | POST | `/system/dict/data` | `system:dict:add` |
| 7.2.5 | 修改字典数据 | PUT | `/system/dict/data` | `system:dict:edit` |
| 7.2.6 | 删除字典数据 | DELETE | `/system/dict/data/{dictCodes}` | `system:dict:remove` |
| 7.2.7 | 导出字典数据 | POST | `/system/dict/data/export` | `system:dict:export` |

**7.2.1 列表**

```
GET {{baseUrl}}/system/dict/data/list?pageNum=1&pageSize=10&dictType=sys_user_sex&dictLabel=&status=
```

**7.2.2 详情**

```
GET {{baseUrl}}/system/dict/data/1
```

**7.2.3 按字典类型获取数据**（前端下拉框常用，免管理权限）

```
GET {{baseUrl}}/system/dict/data/type/sys_user_sex
```

**7.2.4 新增字典数据**

- `POST {{baseUrl}}/system/dict/data`
- Body：

```json
{
  "dictType": "test_dict",
  "dictLabel": "测试标签",
  "dictValue": "1",
  "dictSort": 1,
  "cssClass": "",
  "listClass": "default",
  "isDefault": "Y",
  "status": "0",
  "remark": "接口测试字典数据"
}
```

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| dictType | string | 是 | 所属字典类型 |
| dictLabel | string | 是 | 字典标签，≤100 |
| dictValue | string | 是 | 字典键值，≤100 |
| dictSort | number | 否 | 显示排序 |
| cssClass | string | 否 | 自定义 CSS |
| listClass | string | 否 | 表格回显样式：default/primary/success/info/warning/danger |
| isDefault | string | 否 | 是否默认 Y是 N否 |
| status | string | 否 | 0正常 1停用 |

**7.2.5 修改字典数据**

- `PUT {{baseUrl}}/system/dict/data`
- Body（必带 `dictCode`）：

```json
{
  "dictCode": 200,
  "dictType": "test_dict",
  "dictLabel": "测试标签改",
  "dictValue": "2",
  "dictSort": 1,
  "cssClass": "",
  "listClass": "primary",
  "isDefault": "N",
  "status": "0",
  "remark": "修改"
}
```

**7.2.6 删除字典数据**（支持逗号分隔批量）

```
DELETE {{baseUrl}}/system/dict/data/200
DELETE {{baseUrl}}/system/dict/data/200,201
```

---

## 八、推荐测试顺序

1. （可选）`GET /captchaImage` 获取验证码
2. `POST /login` 登录，自动提取 `token` 到环境变量
3. `GET /getInfo`、`GET /getRouters` 验证鉴权
4. 部门：新增部门 → 查询/修改 → （最后）删除
5. 菜单：新增目录/菜单/按钮 → 查询 → 修改 → 删除
6. 角色：新增角色（关联菜单）→ 修改/数据权限/状态 → 给用户授权 → 删除
7. 用户：新增用户（关联部门、角色、岗位）→ 改状态/重置密码 → 删除
8. 字典：先建字典类型 → 再建字典数据 → `GET /system/dict/data/type/{dictType}` 验证 → 删除数据、删除类型、刷新缓存
9. `POST /logout` 退出

> 测试新增/修改时若返回校验错误（如「xxx不能为空」「长度不能超过 x」），对照本文档字段说明调整即可；业务唯一性校验（账号、手机号、邮箱、角色名、字典类型等）失败会返回 `code:500` + 中文提示。
