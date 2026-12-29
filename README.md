# RuoYi-Vue（个人定制版）

基于开源项目 [RuoYi-Vue](https://gitee.com/y_project/RuoYi-Vue)（v3.9.2，MIT 协议）二次开发的**接口自动化测试被测系统**。

上游提供：Spring Boot 后台管理框架（用户/角色/菜单/部门等系统管理模块、Spring Security + JWT 认证、MyBatis + PageHelper）。

本仓库在开源基础上的定制内容：

- **本地环境适配**：服务端口 8081、数据源/Redis 连接配置、日志与上传路径改为 `${user.home}` 通用路径（本地与 CI 通用）
- **Swagger 扫描路径扩展**：覆盖自建测试桩包 `com.ruoyi.admin.controller`
- **连通性测试桩**：[MyTestController](ruoyi-admin/src/main/java/com/ruoyi/admin/controller/MyTestController.java)
- **测试辅助 SQL**：[sql/](sql/) 下菜单备份/恢复、测试数据清理脚本
- **配套测试框架**：[ruoyi_api_test](https://github.com/wuguxing/ruoyi_api_test) —— pytest + YAML 数据驱动 + Allure，含 401/403/200 权限维度、响应层+落库层双保险断言、GitHub Actions 全自动流水线（CI 中本仓库会被自动拉取、打包、启动后执行全量回归）

## 本地启动

```bash
# 依赖：JDK 8、MySQL 8（导入 sql/ry_20260417.sql 与 sql/quartz.sql）、Redis
mvn package -DskipTests
java -jar ruoyi-admin/target/ruoyi-admin.jar
# 验证：curl http://127.0.0.1:8081/captchaImage
```

默认账号 admin / admin123，验证码开关在后台【系统管理-参数设置】（接口自动化需为 false）。
