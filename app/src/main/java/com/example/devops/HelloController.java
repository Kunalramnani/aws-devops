package com.example.devops;

import java.util.Map;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class HelloController {
    @GetMapping("/api/hello")
    public Map<String, String> hello() {
        return Map.of(
            "message", "Hello from the AWS DevOps project!",
            "platform", "Amazon EKS",
            "registry", "Amazon ECR",
            "database", "Amazon RDS PostgreSQL"
        );
    }
}
