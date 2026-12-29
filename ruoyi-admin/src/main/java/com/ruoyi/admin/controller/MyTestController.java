package com.ruoyi.admin.controller;

import com.ruoyi.common.core.domain.AjaxResult;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/mytest")
public class MyTestController {

    @GetMapping("/user/list")
    public AjaxResult testUserList() {
        return AjaxResult.success("测试接口连通成功！");
    }
}
