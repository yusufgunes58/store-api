package com.example.store_api.system.controller;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

@RestController
public class VersionController {

    private final String appVersion;

    public VersionController(
            @Value("${APP_VERSION:v1}") String appVersion
    ) {
        this.appVersion = appVersion;
    }

    @GetMapping("/version")
    public Map<String, String> getVersion() {
        return Map.of("version", appVersion);
    }
}
