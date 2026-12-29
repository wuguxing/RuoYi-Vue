-- =====================================================================
-- 清理接口测试残留数据 (生成于 2026-11-26)
-- 保留: 用户 151 (斯蒂芬/cjj-test)、全部标准 RuoYi 数据
-- 注意: sys_dept 105 "测试部门" 是标准数据, 不在删除范围内
-- 执行:
--   mysql -h127.0.0.1 -uroot -p123456 ruoyi < cleanup_test_data.sql
-- =====================================================================
use ruoyi;

-- 1. 测试用户 169 (test001/测试用户), 及其角色关联
delete from sys_user where user_id = 169;
delete from sys_user_role where user_id = 169;

-- 2. 孤儿的用户-角色关联 (指向已不存在的用户, 测试时建了又删留下的)
delete ur from sys_user_role ur
  left join sys_user u on u.user_id = ur.user_id
  where u.user_id is null;

-- 3. 测试角色 100 (测试角色), 及其所有关联
delete from sys_role where role_id = 100;
delete from sys_role_menu where role_id = 100;
delete from sys_role_dept where role_id = 100;
delete from sys_user_role where role_id = 100;

-- 4. 测试部门 200/201 (测试部门改)、202 (测试部门)
--    注意: 105 "测试部门" 是标准数据, 保留
delete from sys_dept where dept_id in (200, 201, 202);

-- 5. 测试字典 101 (测试字典/test_dict) 及其字典数据
delete from sys_dict_type where dict_id = 101;
delete from sys_dict_data where dict_type = 'test_dict';

-- 6. 清空测试产生的操作日志和登录日志
truncate table sys_oper_log;
truncate table sys_logininfor;

-- ============ 验证 (执行后应全部为 0, 用户只剩 admin 和 斯蒂芬) ============
select count(*) as orphan_user_role from sys_user_role ur
  left join sys_user u on u.user_id = ur.user_id where u.user_id is null;
select count(*) as test_users from sys_user where user_id = 169;
select count(*) as test_roles from sys_role where role_id = 100;
select count(*) as test_depts from sys_dept where dept_id in (200,201,202);
select count(*) as test_dicts from sys_dict_type where dict_id = 101;
select count(*) as oper_log_cnt from sys_oper_log;
select count(*) as logininfor_cnt from sys_logininfor;
