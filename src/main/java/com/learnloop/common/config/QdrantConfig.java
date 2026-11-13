package com.learnloop.common.config;

import io.qdrant.client.QdrantClient;
import io.qdrant.client.QdrantGrpcClient;
import org.springframework.ai.vectorstore.qdrant.autoconfigure.QdrantVectorStoreProperties;
import org.springframework.boot.autoconfigure.condition.ConditionalOnMissingBean;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.time.Duration;

/**
 * 覆盖 Spring AI 自动配置的 QdrantClient，解决启动阶段外部连接超时问题：
 * 1) 关闭客户端/服务端版本兼容性检查（客户端 1.13 与服务端 1.20 只是告警，不影响调用）；
 * 2) 为所有 gRPC 调用设置超时，Qdrant 不可达时 5s 内快速失败，而不是无限期阻塞启动。
 */
@Configuration
public class QdrantConfig {

    private static final Duration REQUEST_TIMEOUT = Duration.ofSeconds(5);

    @Bean
    @ConditionalOnMissingBean(QdrantClient.class)
    public QdrantClient qdrantClient(QdrantVectorStoreProperties properties) {
        QdrantGrpcClient grpcClient = QdrantGrpcClient
                .newBuilder(properties.getHost(), properties.getPort(), properties.isUseTls(), false)
                .withTimeout(REQUEST_TIMEOUT)
                .build();
        return new QdrantClient(grpcClient);
    }
}
