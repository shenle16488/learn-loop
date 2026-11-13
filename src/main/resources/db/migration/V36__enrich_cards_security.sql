-- V36: Spring Security 领域 7 张知识卡正文加厚
-- 背景：V19-V31 已执行且不可修改，这里用 UPDATE 覆盖 knowledge_card.content，将简略卡片扩写至 5000-6500 字符
-- 约定：content 为 MySQL 单引号字符串；正文中的英文单引号写成两个单引号，反斜杠写成两个反斜杠
-- 影响：每张卡 version 自增 1

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：HTTP 请求经过 Servlet Filter、Spring Boot 自动装配、认证与授权的区别。

**概念地图**

```
Spring Security 过滤器链
├── 入口：DelegatingFilterProxy → FilterChainProxy
├── 链：SecurityFilterChain 按 @Order 匹配，第一个命中即返回
├── 过滤器：上下文 → 认证 → 异常 → 授权，顺序固定
└── 数据：Authentication 存入 SecurityContext
```

学完能做什么：画出请求的安全路径，解释 permitAll 为何仍经过过滤器，能定位 401 与 403。

## 一句话理解

生活化类比：进写字楼要过几道关卡，保安核对工牌（认证）、电梯刷卡限制楼层（授权）、有人硬闯时登记（异常处理），只能按顺序过。

技术定义：基于 Servlet Filter 的认证授权框架，把读身份、验身份、做决策、处理失败拆成单一职责的过滤器，串成责任链。

## 为什么需要它

早期每个接口手写 if 判断是否登录、是否有权限，接口一多必然漏写，规则散落几百处，CSRF 也没人统一处理。

框架把这些固化到过滤器链：默认安全响应头、统一异常、统一身份读取与决策。代价是抽象多，不理解链与顺序就无从下手。

## 核心概念逐个讲

**1. DelegatingFilterProxy 与 FilterChainProxy**

是什么：前者注册在 Servlet 容器，只把调用转给 `springSecurityFilterChain`；后者持有全部 `SecurityFilterChain` 并负责调度。

生活例子：前台只把你带到部门，主管再决定走哪条流程。

代码里：`/actuator/beans` 能看到代理目标是 `FilterChainProxy`。

**2. 匹配顺序：第一个命中即返回**

是什么：多条链按 `@Order` 从小到大，`FilterChainProxy` 只执行第一条匹配的链。

生活例子：快递分拣，进了第一个格子就不会再进第二个。

代码里：`http.securityMatcher("/api/**")` 声明管辖范围，兜底链必须放最后。

**3. 过滤器执行顺序**

是什么：固定顺序为 `SecurityContextHolderFilter`（上下文）、`LogoutFilter`（退出）、`UsernamePasswordAuthenticationFilter`（表单）、`BearerTokenAuthenticationFilter`（令牌）、`ExceptionTranslationFilter`（401/403）、`AuthorizationFilter`（裁决）。

生活例子：不同窗口办不同业务，不相关就走到下一个窗口。

代码里：顺序由框架固定，只能用 `addFilterBefore/addFilterAfter` 插入自定义过滤器。

**4. 上下文、异常与授权**

是什么：`SecurityContextHolderFilter` 只加载不自动保存；`ExceptionTranslationFilter` 把认证异常转 401、授权异常转 403；`AuthorizationFilter` 用 `AuthorizationManager` 做最终裁决。

生活例子：临时通行证出门回收，队长处理队伍后面的冲突，最后一道闸机决定放不放行。

代码里：401 由 `AuthenticationEntryPoint` 产生，403 由 `AccessDeniedHandler` 产生，规则写在 `authorizeHttpRequests`。

## 它是怎么工作的

1. Tomcat 执行到 `DelegatingFilterProxy`，代理取出 `FilterChainProxy`。
2. 遍历链列表，命中第一条 `SecurityFilterChain`。
3. `SecurityContextHolderFilter` 装载上下文，认证过滤器按请求类型认证并写入 `Authentication`。
4. `ExceptionTranslationFilter` 包住下游，`AuthorizationFilter` 做最终裁决。
5. 通过进 Controller，失败返回 401/403，请求结束清理 ThreadLocal。

## 完整示例一：最小可运行

```java
@SpringBootApplication
public class App {
    public static void main(String[] a) { SpringApplication.run(App.class, a); }

    @Bean
    SecurityFilterChain chain(HttpSecurity http) throws Exception {
        http.authorizeHttpRequests(x -> x
                .requestMatchers("/public/**").permitAll()
                .anyRequest().authenticated())
            .httpBasic(Customizer.withDefaults());
        return http.build();
    }
    @Bean UserDetailsService users(PasswordEncoder pe) {
        return new InMemoryUserDetailsManager(
            User.withUsername("tom").password(pe.encode("123456")).roles("USER").build());
    }
    @Bean PasswordEncoder pe() { return new BCryptPasswordEncoder(); }

    @RestController
    static class Api {
        @GetMapping("/public/hi") String hi() { return "hi"; }
        @GetMapping("/api/me") String me(Authentication a) { return a.getName(); }
    }
}
```

运行结果：`/public/hi` 返回 200，`/api/me` 返回 401，带 Basic 凭据后返回 tom。

解释：`authorizeHttpRequests` 配的是裁决规则，不是「是否进链」；`httpBasic` 提供 `BasicAuthenticationEntryPoint`，所以未认证返回 401。若两种认证方式都不配，默认用 `Http403ForbiddenEntryPoint`，未登录返回 403，这是常见误判点。

## 完整示例二：真实项目场景

```java
@Configuration
@EnableWebSecurity
public class ProdConfig {
    private final JwtFilter jwtFilter;
    ProdConfig(JwtFilter f) { this.jwtFilter = f; }

    @Bean @Order(1)
    SecurityFilterChain actuator(HttpSecurity http) throws Exception {
        return http.securityMatcher("/actuator/health")
            .csrf(c -> c.disable())
            .authorizeHttpRequests(a -> a.anyRequest().permitAll())
            .build();
    }

    @Bean @Order(2)
    SecurityFilterChain api(HttpSecurity http) throws Exception {
        return http.securityMatcher("/api/**")
            .csrf(c -> c.disable())
            .cors(Customizer.withDefaults())
            .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(a -> a
                .requestMatchers("/api/auth/**").permitAll()
                .anyRequest().authenticated())
            .exceptionHandling(e -> e
                .authenticationEntryPoint((q, r, x) -> r.setStatus(401))
                .accessDeniedHandler((q, r, x) -> r.setStatus(403)))
            .addFilterBefore(jwtFilter, UsernamePasswordAuthenticationFilter.class)
            .build();
    }
}
```

与示例一区别：用 `securityMatcher` 切成两条链，优先级由 `@Order` 决定；显式 `STATELESS`，不建 Session；自定义 401/403；JWT 过滤器插在 `UsernamePasswordAuthenticationFilter` 之前，保证认证先于授权。若第二条链误用 `requestMatchers`，它会兜住所有请求，后面的链永不执行。

## 版本演进与差异对比

| 版本/方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| 5.4 | 2021 | 引入 `SecurityFilterChain` Bean | 推荐 |
| 5.7 | 2022 | 废弃 `WebSecurityConfigurerAdapter` | 推荐 |
| 6.0 | 2022 | 删除适配器，`AuthorizationFilter` 取代旧拦截器 | 推荐 |
| 6.5 / Boot 3.5 | 2025 | `requestMatchers` 取代 `antMatchers` | 当前首选 |

旧写法（5.x，6.x 已删除）：

```java
class OldConfig extends WebSecurityConfigurerAdapter {
    protected void configure(HttpSecurity http) throws Exception {
        http.authorizeRequests().antMatchers("/public/**").permitAll()
            .anyRequest().authenticated().and().formLogin();
    }
}
```

新写法即示例一的 Bean 形式：`SecurityFilterChain` 由 `@Bean` 注册，可多条、可组合、可测试，不必继承。

## 常见误区与自测

**误区一：`permitAll()` 的请求不经过过滤器链。** 错误理解：以为放行等于绕过。为什么错：它只让 `AuthorizationFilter` 通过，链照常执行。正确理解：完全跳过用 `WebSecurityCustomizer`，但会丢掉安全响应头。

**误区二：多条链会依次执行。** 错误理解：以为像拦截器一样叠加。为什么错：`FilterChainProxy` 命中第一条就返回。正确理解：链之间互斥，叠加逻辑写进同一条链。

**误区三：新线程也能拿到当前用户。** 错误理解：`new Thread(() -> SecurityContextHolder.getContext().getAuthentication())`。为什么错：上下文在 ThreadLocal，子线程拿不到。正确理解：用 `DelegatingSecurityContextExecutor` 包装线程池。

**误区四：自定义过滤器加 `@Component` 就进安全链。** 错误理解：以为 Spring 自动编排。为什么错：它只被注册成普通 Servlet Filter，通常排在安全链之外。正确理解：必须 `addFilterBefore/addFilterAfter` 显式插入。

## 自测/面试问题及简答

**Q1：DelegatingFilterProxy 与 FilterChainProxy 的区别？** A：前者只是容器里的代理做转发，后者持有所有链并负责匹配调度。

**Q2：为什么 permitAll 的接口仍执行 JWT 过滤器？** A：许可只影响授权裁决，不影响链执行。

**Q3：`@Order` 有什么用？** A：决定链的匹配优先级，越小越先，第一个命中即返回。

**Q4：401 和 403 由谁产生？** A：401 由 `AuthenticationEntryPoint`，403 由 `AccessDeniedHandler`。

**Q5：6.x 为什么没有 `SecurityContextPersistenceFilter`？** A：被 `SecurityContextHolderFilter` 取代，只加载不自动保存。

**Q6：`AuthorizationFilter` 与旧拦截器的区别？** A：基于 `AuthorizationManager`，函数式可组合，6.0 已移除旧实现。

**Q7：怎样让路径完全跳过安全过滤器？** A：`WebSecurityCustomizer` 的 `ignoring()`，但会失去全部保护。

**Q8：无状态场景上下文由谁写入？** A：自定义 JWT 过滤器验签后写入，框架提供容器与清理。', version = version + 1 WHERE knowledge_point_id = 1528;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：HTTP Header、Base64、HMAC、分布式系统为什么不喜欢 Session。

**概念地图**

```
JWT 令牌体系
├── 结构：Header（算法）· Payload（声明）· Signature（签名）
├── 算法：HS256 对称 / RS256 非对称 / ES256 椭圆曲线
├── 工具：jjwt 0.12.x、nimbus-jose-jwt
├── 双令牌：Access 分钟级 / Refresh 天级且可轮换
└── 失效控制：黑名单、版本号、短过期 + 刷新
```

学完能做什么：独立签发与校验，设计双令牌与退出登录，解释 JWT 为何无法立即失效。

## 一句话理解

生活化类比：演唱会手环，工作人员盖一个只有他们能验的防伪章，印着座位号和有效期，改一个字章就对不上。

技术定义：把声明序列化后用密钥签名的字符串令牌，服务端不存会话即可验明身份。签名保证完整性，不保证机密性。

## 为什么需要它

Session 多实例要共享存储、移动端对 Cookie 不友好、微服务每个服务都要回查会话。JWT 把身份放进令牌，服务端只验签，天然适合水平扩展。

代价是体积大、Payload 明文可读、到期前无法收回，所以必须配短过期、Refresh Token、黑名单或版本号。

## 核心概念逐个讲

**1. 三段结构**

是什么：`Header.Payload.Signature`，三段都是 Base64URL，用点号连接。

生活例子：快递面单三联，收件信息、物品信息、防撕标签，撕了标签就作废。

**2. 签名与加密**

是什么：签名解决完整性，加密解决机密性；JWS 只做签名，加密要用 JWE。

生活例子：明信片盖火漆印，内容人人可读，但没人能悄悄改。

**3. HS256 与 RS256**

是什么：HS256 签发验签共用一个 secret（HMAC-SHA256），快但需各方共享密钥；RS256 私钥签、公钥验，公钥可公开，适合多服务与第三方接入。

生活例子：HS256 像所有保安共用一把钥匙；RS256 像总部才有公章，门店只拿样本验真伪。

代码里：`Keys.hmacShaKeyFor(secret.getBytes(UTF_8))` 需至少 32 字节；`signWith(privateKey, Jwts.SIG.RS256)` 后资源服务只配公钥。

**4. 标准声明**

是什么：`sub` 主体、`iat` 签发时间、`exp` 过期、`jti` 唯一 ID、`iss` 签发者、`aud` 受众。

生活例子：身份证上的姓名、有效期、签发机关，全国通用。

代码里：`Jwts.builder().subject("u-1001").id(UUID.randomUUID().toString())`。

**5. 双令牌与轮换**

是什么：Access 15 到 30 分钟，Refresh 7 到 30 天且存服务端；每次刷新换新并作废旧令牌，旧令牌再出现即判定重放。

生活例子：门禁卡短期，续卡凭证长期，过期拿凭证换新卡，旧凭证当场作废。

代码里：Redis 存 `refresh:{jti}`，刷新时删旧写新。

**6. 主动失效**

是什么：黑名单把 jti 存到 exp 为止；版本号在用户维度递增，改密码后旧令牌全部失效。

生活例子：门禁卡丢了挂失，或整批换卡。

代码里：过滤器验签后再查 `blacklist:{jti}`。

## 它是怎么工作的

签发：登录校验通过后写 `sub`、`roles`、`jti`、`iat`、`exp`，签名返回。

校验：拆三段，检查算法白名单，验签，校验 exp、nbf、iss、aud，再查黑名单。

刷新：校验 refresh 存在且未被使用，签发新令牌对并作废旧记录。

## 完整示例一：最小可运行

依赖 jjwt 0.12.6 的 api、impl、jackson 三件套。

```java
public class JwtDemo {
    static final SecretKey KEY = Keys.hmacShaKeyFor(
        "learn-loop-demo-secret-key-please-change-32bytes".getBytes(StandardCharsets.UTF_8));

    public static void main(String[] args) {
        Instant now = Instant.now();
        String token = Jwts.builder().subject("u-1001")
            .claim("roles", List.of("USER", "ADMIN")).id(UUID.randomUUID().toString())
            .issuedAt(Date.from(now)).expiration(Date.from(now.plusSeconds(1800)))
            .signWith(KEY, Jwts.SIG.HS256).compact();
        Claims claims = Jwts.parser().verifyWith(KEY).build()
            .parseSignedClaims(token).getPayload();
        System.out.println(claims.getSubject() + " / " + claims.get("roles"));
    }
}
```

运行结果：

```
u-1001 / [USER, ADMIN]
```

逐段解释：`Keys.hmacShaKeyFor` 生成 HMAC 密钥，不足 256 位直接抛异常；`signWith(KEY, Jwts.SIG.HS256)` 显式指定算法；`parser().verifyWith(KEY).build().parseSignedClaims(token)` 是 0.12 的解析链，旧版 `parserBuilder` 已移除；过期后解析抛 `ExpiredJwtException`。

## 完整示例二：真实项目场景

```java
@Service
public class TokenService {
    private final PrivateKey pri;
    private final PublicKey pub;
    private final StringRedisTemplate redis;
    private final Duration accessTtl = Duration.ofMinutes(15), refreshTtl = Duration.ofDays(7);

    public TokenService(PrivateKey pri, PublicKey pub, StringRedisTemplate redis) {
        this.pri = pri; this.pub = pub; this.redis = redis;
    }

    public TokenPair issue(Long uid, List<String> roles) {
        Instant now = Instant.now();
        String access = Jwts.builder().subject(String.valueOf(uid))
            .claim("roles", roles).id(UUID.randomUUID().toString())
            .issuedAt(Date.from(now)).expiration(Date.from(now.plus(accessTtl)))
            .signWith(pri, Jwts.SIG.RS256).compact();
        String refresh = Jwts.builder().subject(String.valueOf(uid))
            .id(UUID.randomUUID().toString())
            .expiration(Date.from(now.plus(refreshTtl)))
            .signWith(pri, Jwts.SIG.RS256).compact();
        redis.opsForValue().set("refresh:" + refresh.hashCode(), refresh, refreshTtl);
        return new TokenPair(access, refresh);
    }

    public TokenPair rotate(String rt) {
        Long uid = Long.valueOf(parse(rt).getSubject());
        if (!Boolean.TRUE.equals(redis.delete("refresh:" + rt.hashCode())))
            throw new IllegalStateException("refresh token reused");
        return issue(uid, List.of());
    }

    public void blacklist(String at) {
        Claims c = parse(at);
        long remain = c.getExpiration().getTime() - System.currentTimeMillis();
        if (remain > 0) redis.opsForValue().set("blacklist:" + c.getId(), "1", Duration.ofMillis(remain));
    }

    public Claims parse(String token) {
        return Jwts.parser().verifyWith(pub).requireIssuer("learn-loop")
            .build().parseSignedClaims(token).getPayload();
    }

    public record TokenPair(String accessToken, String refreshToken) { }
}
```

与示例一的区别：换 RS256，认证服务持私钥、业务服务只分发公钥；加双令牌与 Redis 轮换，刷新带重放检测；`parse` 加 `requireIssuer` 防止串用；黑名单 TTL 与剩余有效期一致。私钥放 KMS，公钥经 JWKS 暴露。

## 版本演进与差异对比

| 版本/方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| jjwt 0.9.x | 2018 | `setSubject`、`setSigningKey` | 不推荐 |
| jjwt 0.11.x | 2021 | 引入 `Keys`、`parserBuilder()` | 仅维护 |
| jjwt 0.12.x | 2023 | `Jwts.SIG`、`verifyWith`、`parseSignedClaims` | 当前首选 |
| Access + Refresh | 当前主流 | 轮换、可撤销 | 推荐 |

旧写法（0.9）：

```java
String token = Jwts.builder().setSubject("u-1001")
    .signWith(SignatureAlgorithm.HS256, "secret").compact();
Claims claims = Jwts.parser().setSigningKey("secret").parseClaimsJws(token).getBody();
```

新写法即示例一：`subject`、`signWith(key, Jwts.SIG.HS256)`、`parser().verifyWith(key).build().parseSignedClaims(t)`；配置也从适配器加 `.and()` 换成 `SecurityFilterChain` Bean 加 Lambda DSL。

## 常见误区与自测

**误区一：JWT 是加密的，别人看不到。** 错误理解：把手机号、身份证放 Payload。为什么错：Payload 只是 Base64URL 编码，任何工具都能解出明文。正确理解：只放 ID、角色等非敏感数据。

**误区二：exp 设短就等于立即失效。** 错误理解：改密码后旧令牌马上不能用。为什么错：令牌无状态，签名有效且未过期就会被接受。正确理解：加黑名单或 tokenVersion，改密码时版本加一。

**误区三：HS256 的 secret 随便写。** 错误理解：`secret` 设成 `abc123`。为什么错：短密钥可被离线爆破。正确理解：至少 32 字节随机值，放环境变量或配置中心。

**误区四：Refresh Token 不用轮换。** 错误理解：刷新时原样返回旧 refresh。为什么错：泄露后可长期续期，无法与正常用户区分。正确理解：每次换新并作废旧记录，复用即全量下线。

## 自测/面试问题及简答

**Q1：JWT 三段是什么？** A：Header、Payload、Signature，前两段参与签名。

**Q2：HS256 和 RS256 怎么选？** A：服务少用 HS256，多团队、需公开验签用 RS256。

**Q3：为什么 JWT 无法主动失效？** A：服务端不存会话，验签通过即认可，需黑名单或版本号。

**Q4：Refresh Token 为什么存服务端？** A：需要撤销、轮换与重放检测。

**Q5：什么是刷新令牌轮换？** A：每次刷新签发新 refresh 并删除旧记录，旧令牌出现即视为泄露。

**Q6：JWT 过滤器放哪？** A：`UsernamePasswordAuthenticationFilter` 之前，保证授权前写入身份。

**Q7：`alg: none` 攻击怎么防？** A：固定算法白名单并强制验签，0.12 的 `verifyWith` 已覆盖。

**Q8：时钟偏移误判怎么办？** A：允许 30 到 60 秒 `clockSkewSeconds`。

**Q9：登出后 Access Token 还能用吗？** A：默认能用到过期，立即失效需把 jti 加黑名单，TTL 设为剩余有效期。', version = version + 1 WHERE knowledge_point_id = 1529;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：过滤器链、JWT 签发解析、Spring MVC 的 `@RestController`。

**概念地图**

```
Spring Security + JWT
├── 登录：AuthenticationManager → ProviderManager → DaoAuthenticationProvider
├── 签发：JwtEncoder 或 jjwt → Access + Refresh
├── 校验：JwtAuthFilter extends OncePerRequestFilter
├── 上下文：SecurityContextHolder（STATELESS 不落 Session）
├── 失败：AuthenticationEntryPoint（401）/ AccessDeniedHandler（403）
└── 授权：authorizeHttpRequests + @PreAuthorize
```

学完能做什么：搭出登录、鉴权、刷新、登出四条链路，并说清每步由谁负责。

## 一句话理解

生活化类比：公司门禁，前台发工牌（登录），闸机刷卡验真伪（过滤器验签），电梯按等级放行（授权），工牌丢了挂失（黑名单）。

技术定义：用无状态令牌替代 Session：登录换令牌，请求带令牌，过滤器验签后写上下文，授权据此裁决。

## 为什么需要它

Session 集群下要共享存储、处理粘性会话；移动端与小程序的 Cookie 支持不稳定；前后端分离后跨域携带 Cookie 还要处理 SameSite 与 CORS。

JWT 把身份放进请求头，服务端只做验签，任何实例都能独立处理。代价是令牌无法立即作废，必须配合短过期、刷新令牌与黑名单，校验逻辑还要自己串起来，这正是本卡要解决的。

## 核心概念逐个讲

**1. AuthenticationManager 与 ProviderManager**

是什么：认证入口，`ProviderManager` 依次尝试多个 `AuthenticationProvider`，`DaoAuthenticationProvider` 负责查库比对密码。

生活例子：前台把证件递给几个窗口，第一个能办的给出结果。

代码里：`DaoAuthenticationProvider` 注入 `UserDetailsService` 与 `PasswordEncoder`。

**2. JwtAuthFilter**

是什么：继承 `OncePerRequestFilter`，从 `Authorization: Bearer xxx` 取令牌，验签后构造 `UsernamePasswordAuthenticationToken` 写入上下文；失败不抛异常，交给后续异常翻译过滤器。

生活例子：闸机只验票，不决定你去哪个站台。

代码里：`addFilterBefore(jwtFilter, UsernamePasswordAuthenticationFilter.class)`。

**3. 无状态与 SecurityContext**

是什么：`SessionCreationPolicy.STATELESS` 让框架不创建 Session，上下文只存在于当前请求的 ThreadLocal。

生活例子：一次性访客证，出门回收。

代码里：需手动 `SecurityContextHolder.getContext().setAuthentication(auth)`。

**4. 401 与 403 的分工**

是什么：未认证或令牌无效走 `AuthenticationEntryPoint` 返回 401；已认证但权限不足走 `AccessDeniedHandler` 返回 403。

生活例子：没有工牌进不了楼（401），有工牌但进不了机房（403）。

代码里：`exceptionHandling` 配 `authenticationEntryPoint` 与 `accessDeniedHandler`。

**5. 方法级授权**

是什么：`@EnableMethodSecurity` 开启后，`@PreAuthorize("hasRole(''ADMIN'')")` 由 AOP 拦截器在方法调用前求值。

生活例子：进楼之后，会议室门上还贴着准入名单。

代码里：SpEL 里 `hasRole` 会自动补 `ROLE_` 前缀，`hasAuthority` 不补。

## 它是怎么工作的

1. 客户端 POST 用户名密码到 `/api/auth/login`。
2. `AuthenticationManager` 校验，成功后取出权限列表。
3. 签发 Access 与 Refresh，Refresh 的 jti 存 Redis。
4. 后续请求带 `Authorization: Bearer access`。
5. `JwtAuthFilter` 验签、查黑名单、写上下文，`AuthorizationFilter` 与 `@PreAuthorize` 依次裁决。

## 完整示例一：最小可运行

```java
@SpringBootApplication
public class App {
    public static void main(String[] args) { SpringApplication.run(App.class, args); }

    @Bean SecurityFilterChain chain(HttpSecurity http, JwtFilter jwt) throws Exception {
        return http.csrf(c -> c.disable())
            .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(a -> a
                .requestMatchers("/api/auth/**").permitAll()
                .anyRequest().authenticated())
            .addFilterBefore(jwt, UsernamePasswordAuthenticationFilter.class)
            .build();
    }

    @Bean PasswordEncoder pe() { return new BCryptPasswordEncoder(); }

    @Bean UserDetailsService users(PasswordEncoder pe) {
        return new InMemoryUserDetailsManager(
            User.withUsername("tom").password(pe.encode("123456")).roles("USER").build());
    }
}

@Component
class JwtFilter extends OncePerRequestFilter {
    private final SecretKey key;
    JwtFilter(@Value("${jwt.secret}") String secret) {
        this.key = Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
    }

    @Override
    protected void doFilterInternal(HttpServletRequest req, HttpServletResponse res,
                                    FilterChain chain) throws ServletException, IOException {
        String h = req.getHeader("Authorization");
        if (h != null && h.startsWith("Bearer ")) {
            try {
                Claims c = Jwts.parser().verifyWith(key).build()
                    .parseSignedClaims(h.substring(7)).getPayload();
                var auth = new UsernamePasswordAuthenticationToken(c.getSubject(), null,
                    List.of(new SimpleGrantedAuthority("ROLE_USER")));
                SecurityContextHolder.getContext().setAuthentication(auth);
            } catch (JwtException ignored) { }
        }
        chain.doFilter(req, res);
    }
}
```

运行结果：不带令牌访问受保护接口返回 401，带令牌返回 200。注意过滤器捕获异常后必须继续 `chain.doFilter`，让后续 `AuthorizationFilter` 判定为未认证，而不是把 500 抛给前端。

## 完整示例二：真实项目场景

```java
@RestController
@RequestMapping("/api/auth")
class AuthController {
    private final AuthenticationManager am;
    private final TokenService tokens;

    @PostMapping("/login")
    TokenPair login(@RequestBody LoginReq req) {
        var auth = am.authenticate(
            new UsernamePasswordAuthenticationToken(req.username(), req.password()));
        var roles = auth.getAuthorities().stream()
            .map(GrantedAuthority::getAuthority).toList();
        return tokens.issue(req.username(), roles);
    }

    @PostMapping("/refresh")
    TokenPair refresh(@RequestBody RefreshReq req) {
        return tokens.rotate(req.refreshToken());
    }

    @PostMapping("/logout")
    void logout(@RequestHeader("Authorization") String h) {
        tokens.blacklist(h.substring(7));
    }
}
```

与示例一的区别：认证交给 `AuthenticationManager` 而非手写比对；角色从数据库加载后写进令牌；新增刷新与登出链路；令牌服务集中处理签名、轮换与黑名单。生产还要给登录接口加限流与失败计数，令牌只走 HTTPS。

## 版本演进与差异对比

| 版本/方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| 5.x 适配器 | 2018-2021 | 继承 `WebSecurityConfigurerAdapter`，`.and()` 链式 | 不推荐 |
| 6.0 | 2022 | 删除适配器，Lambda DSL 与 `AuthorizationFilter` | 推荐 |
| 6.1 | 2023 | 授权规则支持 `AuthorizationManager` 组合 | 推荐 |
| 6.5 / Boot 3.5 | 2025 | `requestMatchers` 统一，默认响应头更严格 | 当前首选 |

旧写法把认证、会话策略、路径规则都塞进一个 `configure` 方法，靠 `.and()` 串联，无法声明多条链。

新写法把配置拆成 `@Bean`，每条链只声明自己的匹配范围与职责，测试时可用 `MockMvc` 单独验证。

## 常见误区与自测

**误区一：无状态就该关 CSRF。** 错误理解：所有项目都 `csrf().disable()`。为什么错：只有纯令牌、不依赖 Cookie 的场景才安全。正确理解：浏览器会自动带 Cookie 时必须保留 CSRF 防护。

**误区二：过滤器里抛异常更直观。** 错误理解：验签失败直接 `throw new RuntimeException`。为什么错：会绕过 `ExceptionTranslationFilter`，返回 500 而非 401。正确理解：清空上下文并放行，或交给 `AuthenticationEntryPoint`。

**误区三：权限只写在 URL 规则里。** 错误理解：`/api/**` 配了登录就够。为什么错：同一 URL 下不同操作需要不同权限。正确理解：URL 级粗控加方法级 `@PreAuthorize` 细控。

**误区四：登出就是删前端令牌。** 错误理解：清掉 localStorage 就算退出。为什么错：令牌仍然有效到过期。正确理解：服务端把 jti 加黑名单并撤销 Refresh 记录。

## 自测/面试问题及简答

**Q1：JWT 过滤器为什么放在 `UsernamePasswordAuthenticationFilter` 之前？** A：保证后续授权阶段上下文已就绪。

**Q2：`STATELESS` 之后还需要 `SecurityContextRepository` 吗？** A：默认不需要，上下文只在单次请求内有效。

**Q3：`DaoAuthenticationProvider` 什么时候抛异常？** A：用户不存在、密码不匹配、账号锁定时统一抛 `BadCredentialsException`。

**Q4：如何让令牌立即失效？** A：jti 黑名单或用户维度 tokenVersion，两者都要设 TTL。

**Q5：`@PreAuthorize` 不生效的常见原因？** A：忘记 `@EnableMethodSecurity`，或同类内部调用绕过代理。', version = version + 1 WHERE knowledge_point_id = 1530;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：HTTP 302 重定向、Cookie 与 Session、JWT、对称与非对称密钥。

**概念地图**

```
OAuth2 授权码 + PKCE
├── 四个角色：资源所有者、客户端、授权服务器、资源服务器
├── 四种模式：授权码、隐式、密码、客户端凭证
├── 关键参数：response_type、client_id、redirect_uri、scope、state、code_challenge
├── 令牌：access_token、refresh_token、id_token（OIDC）
├── Spring 组件：oauth2-client、authorization-server、resource-server
└── 安全点：state 防 CSRF、PKCE 防拦截、redirect_uri 白名单
```

学完能做什么：用 GitHub 登录自己的应用，说清每一步重定向与校验，并能自建授权服务器。

## 一句话理解

生活化类比：酒店代客停车，你把车钥匙交给门童（授权码），门童只能停车不能开后备箱（scope），停完把钥匙还你（换取令牌）。

技术定义：让第三方在用户授权下拿到有限权限的令牌，而不接触用户密码；授权码模式用一次性 code 换令牌，PKCE 再给 code 加一道校验。

## 为什么需要它

如果每个第三方应用都让用户输入账号密码，密码就散落在无数系统里，且无法限制对方能做什么、能访问多久。

OAuth2 把授权拆成三步：用户在授权服务器登录并同意授权范围，客户端拿到一次性授权码，客户端用码换令牌。用户密码只留在授权服务器，令牌可限范围、限时长、可撤销。

## 核心概念逐个讲

**1. 四个角色**

是什么：资源所有者（用户）、客户端（你的应用）、授权服务器（发令牌）、资源服务器（存数据）。

生活例子：你、代客泊车员、酒店前台、停车场。

代码里：GitHub 兼任授权服务器与资源服务器，你的应用是客户端。

**2. 授权码模式**

是什么：前端跳授权页，用户同意后回调带 code，后端用 code 加 client_secret 换令牌。code 只能用一次且短命。

生活例子：取餐码，出示一次即核销。

代码里：`/oauth2/authorization/github` 触发，回调地址是 `/login/oauth2/code/github`。

**3. PKCE**

是什么：客户端生成 code_verifier，哈希成 code_challenge 随授权请求发出，换令牌时再送原文比对，防止 code 被截获后直接使用。

生活例子：寄存行李拿半张票，取件时对上另一半。

代码里：公共客户端（SPA、App）必须用 `S256`，机密客户端可选。

**4. OIDC 与 id_token**

是什么：OAuth2 只解决授权，OIDC 在其上加一层身份认证，返回 JWT 格式的 id_token，含 `sub`、`email` 等声明。

生活例子：OAuth2 是门禁卡，OIDC 是门禁卡加身份证。

代码里：scope 里带 `openid` 才会返回 id_token。

**5. state 与 redirect_uri 校验**

是什么：state 随机串随请求发出、回调时比对，防 CSRF；redirect_uri 必须与注册值完全一致，防 code 被送到攻击者域名。

生活例子：取件时报手机号后四位，防止冒领。

代码里：`OAuth2AuthorizationRequestRedirectFilter` 把 state 存进会话。

**6. 四种模式怎么选**

是什么：授权码适合有后端的 Web；授权码加 PKCE 适合 SPA 与 App；客户端凭证适合服务间无用户场景；密码模式与隐式模式已被 OAuth2.1 移除。

生活例子：柜台办理、自助机办理、内部员工通道，各有适用人群。

代码里：Spring 客户端默认走授权码，配置 `client-authentication-method` 为 `none` 时自动启用 PKCE。

## 它是怎么工作的

1. 用户点登录，浏览器跳到授权服务器，带 client_id、redirect_uri、scope、state、code_challenge。
2. 用户在授权服务器登录并同意。
3. 授权服务器 302 回 redirect_uri，附 code 与 state。
4. 后端校验 state，用 code 加 client_secret（及 code_verifier）换令牌。
5. 拿到 access_token 后调资源接口，或解析 id_token 建立本地会话。

```
浏览器 → /oauth2/authorization/github
  ▼ 302
GitHub 授权页（登录 + 同意）
  ▼ 302 ?code=xxx&state=yyy
后端 /login/oauth2/code/github
  ▼ 校验 state → POST /token（code + secret）
  ▼
access_token / id_token
  ▼
读取用户信息 → 绑定本地账号 → 签发本地 JWT
```

## 完整示例一：最小可运行

```yaml
spring:
  security:
    oauth2:
      client:
        registration:
          github:
            client-id: ${GITHUB_CLIENT_ID}
            client-secret: ${GITHUB_CLIENT_SECRET}
            scope: read:user
```

```java
@Configuration
@EnableWebSecurity
public class OAuthConfig {
    @Bean
    SecurityFilterChain chain(HttpSecurity http) throws Exception {
        return http
            .authorizeHttpRequests(a -> a
                .requestMatchers("/", "/login**").permitAll()
                .anyRequest().authenticated())
            .oauth2Login(Customizer.withDefaults())
            .build();
    }
}
```

运行结果：访问 `/` 匿名可看；访问 `/me` 自动跳 GitHub；授权后回到 `/me`，`@AuthenticationPrincipal OAuth2User` 里能读到 `login`、`id` 等属性。

## 完整示例二：真实项目场景

```java
@Service
public class GithubUserService extends DefaultOAuth2UserService {
    private final UserRepo repo;

    @Override
    public OAuth2User loadUser(OAuth2UserRequest req) {
        OAuth2User u = super.loadUser(req);
        String githubId = String.valueOf(u.getAttributes().get("id"));
        User local = repo.findByGithubId(githubId).orElseGet(() -> repo.save(
            User.createFromGithub(githubId, (String) u.getAttributes().get("login"))));
        List<GrantedAuthority> authorities = local.getRoles().stream()
            .map(r -> new SimpleGrantedAuthority("ROLE_" + r)).toList();
        return new DefaultOAuth2User(authorities, u.getAttributes(), "id");
    }
}
```

把 `userService` 指向它，再在成功处理器里签发本地 JWT：

```java
http.oauth2Login(o -> o
    .userInfoEndpoint(u -> u.userService(githubUserService))
    .successHandler((req, res, auth) -> {
        res.setContentType("application/json");
        res.getWriter().write(tokenService.issue(auth.getName()));
    }));
```

与示例一的区别：第三方身份映射为本地用户，避免每次登录新建账号；权限来自本地角色而非第三方；成功后不再依赖 Session，改为签发本地 JWT；生产还要校验邮箱域名白名单，处理账号合并与解绑。

## 版本演进与差异对比

| 版本/方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| spring-security-oauth2 | 2014-2019 | 一体化实现，已停止维护 | 不推荐 |
| Spring Authorization Server 0.4 | 2022 | 独立项目，支持 OAuth2.1 | 仅维护 |
| 1.x | 2023-2024 | 强制 PKCE、OIDC 完善 | 推荐 |
| 1.5 / Boot 3.5 | 2025 | 与 Security 6.5 对齐 | 当前首选 |

自建授权服务器核心三件套：`RegisteredClientRepository` 注册客户端、`JWKSource` 管理签名密钥、`OAuth2AuthorizationServerConfigurer` 挂到过滤器链并开启 OIDC。

## 常见误区与自测

**误区一：OAuth2 就是登录协议。** 错误理解：拿 access_token 当身份凭证。为什么错：OAuth2 只授权，令牌可能只代表第三方应用的权限。正确理解：身份认证用 OIDC 的 id_token，或拿令牌再查用户信息。

**误区二：隐式模式适合 SPA。** 错误理解：前端直接拿 access_token 更方便。为什么错：令牌暴露在地址栏与历史记录里，已被规范弃用。正确理解：授权码加 PKCE。

**误区三：state 可有可无。** 错误理解：省略 state 少一次校验。为什么错：失去防 CSRF 能力，攻击者可诱导用户绑定攻击者账号。正确理解：随机生成并由服务端比对。

**误区四：redirect_uri 可以模糊匹配。** 错误理解：用通配符方便多环境。为什么错：会被利用把 code 送到攻击者域名。正确理解：逐条精确注册，回调走 HTTPS。

## 自测/面试问题及简答

**Q1：授权码模式为什么比隐式安全？** A：code 由后端换令牌，令牌不经过浏览器地址栏。

**Q2：PKCE 解决什么问题？** A：防止公共客户端的 code 被截获后直接兑换。

**Q3：access_token 与 id_token 区别？** A：前者给资源服务器验权限，后者给客户端验身份。

**Q4：state 存在哪里？** A：默认存 HttpSession，前后端分离时可存 Cookie 或 Redis。

**Q5：refresh_token 什么时候发？** A：客户端认证通过且申请了对应 scope，如 offline_access。

**Q6：如何支持微信登录？** A：按 OAuth2 规范配置授权、令牌、用户信息三个 URI，部分接口需单独适配。

**Q7：令牌应该存在前端哪里？** A：后端会话或 HttpOnly 加密 Cookie 最稳，避免 localStorage 被 XSS 读取。

**Q8：授权服务器和资源服务器可以分离吗？** A：可以，资源服务器只拿公钥或 JWKS 验签，令牌自包含即可。', version = version + 1 WHERE knowledge_point_id = 1531;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：过滤器链、JWT 认证、SQL 与 JPA 基础、Spring AOP 代理。

**概念地图**

```
RBAC 权限模型
├── 表：sys_user、sys_role、sys_permission、sys_user_role、sys_role_permission
├── 粒度：菜单 / 按钮 / 接口 / 数据行
├── 装配：UserDetailsService → GrantedAuthority
├── 校验：authorizeHttpRequests（URL）→ @PreAuthorize（方法）→ Specification（数据）
├── 前缀：ROLE_ 是约定，hasRole 会自动补
└── 缓存：用户权限缓存 + 变更失效
```

学完能做什么：设计五表权限模型，写出 URL 级、方法级、数据级三层校验，并解释 ROLE_ 前缀的坑。

## 一句话理解

生活化类比：公司门禁分三级：进门刷工牌（登录），房间按部门开放（角色），保险柜另设审批人（权限点），同部门的人只能看自己项目（数据权限）。

技术定义：用户通过角色获得权限，权限映射到 URL 或方法，数据权限再按组织与归属过滤。

## 为什么需要它

直接给用户分配权限，人一多就乱：调岗要逐条改，新员工要复制粘贴，审计时说不清谁有什么。

RBAC 把人和权限解耦：人只挂角色，角色挂权限，调岗换角色即可，权限收敛在少数几个角色上，审计有据可查。

## 核心概念逐个讲

**1. 五表模型**

是什么：用户表、角色表、权限表三张主表，加用户角色、角色权限两张关联表；权限用 `code` 表达业务语义，如 `order:read`。

生活例子：员工、岗位、钥匙串，员工挂岗位，岗位挂钥匙。

代码里：关联表必须建联合主键或唯一索引，避免重复授权。

**2. GrantedAuthority 与 ROLE_ 前缀**

是什么：框架只认 `GrantedAuthority` 字符串。`hasRole("ADMIN")` 会自动补成 `ROLE_ADMIN`，`hasAuthority("ADMIN")` 不会。

生活例子：门禁系统只认卡号，不认职位名称。

代码里：数据库存 `ADMIN`，装配时补 `ROLE_`；用 `hasAuthority` 时写全称。

**3. @PreAuthorize 与 SpEL**

是什么：方法调用前求值的表达式，可用 `hasRole`、`hasAuthority`、`hasAnyRole`，也可调用自定义 Bean 做复杂判断。

生活例子：会议室门上的准入名单，进门先核对。

代码里：`@PreAuthorize("@auth.canAccess(#order.ownerId)")` 走自定义权限服务。

**4. 数据权限**

是什么：同一个接口，不同人看到不同行。常见做法是拼 `owner_id` 或部门范围条件，配合 `Specification`、MyBatis 拦截器或行级策略。

生活例子：同一张报表，经理看全公司，组长看本组。

代码里：在查询前从上下文取用户，注入 `where dept_id in (...)`。

**5. 权限缓存**

是什么：每次请求都查五张表代价高，通常把用户权限集合缓存在 Redis 或本地缓存，键为 userId，权限变更时删除。

生活例子：工牌权限存在卡里，不用每次查人事系统。

代码里：改角色后调用 `cache.evict(userId)`，并广播失效。

## 它是怎么工作的

1. 登录时 `UserDetailsService` 按用户名查用户，联表取出角色与权限。
2. 组装 `GrantedAuthority` 集合，放进 `Authentication`。
3. 请求进入 `AuthorizationFilter`，按 URL 规则做第一次裁决。
4. 进入方法时，`@PreAuthorize` 的 AOP 拦截器做第二次裁决。
5. 查询数据前按当前用户拼接数据范围条件。

```
登录 → 五表联查 → authorities = [ROLE_ADMIN, order:read, order:delete]
  ▼
请求 /order/list
  ▼
AuthorizationFilter：URL 规则
  ▼
@PreAuthorize：方法规则（SpEL）
  ▼
数据权限：owner_id / dept_id 条件
  ▼
返回结果
```

## 完整示例一：最小可运行

```java
@Configuration
@EnableWebSecurity
@EnableMethodSecurity
public class RbacConfig {
    @Bean SecurityFilterChain chain(HttpSecurity http) throws Exception {
        return http.csrf(c -> c.disable())
            .authorizeHttpRequests(a -> a
                .requestMatchers("/admin/**").hasRole("ADMIN")
                .requestMatchers("/order/**").hasAuthority("order:read")
                .anyRequest().authenticated())
            .httpBasic(Customizer.withDefaults())
            .build();
    }

    @Bean PasswordEncoder pe() { return new BCryptPasswordEncoder(); }

    @Bean UserDetailsService users(PasswordEncoder pe) {
        var admin = User.withUsername("admin").password(pe.encode("123456"))
            .roles("ADMIN").authorities("order:read", "order:delete").build();
        var guest = User.withUsername("guest").password(pe.encode("123456"))
            .roles("USER").authorities("order:read").build();
        return new InMemoryUserDetailsManager(admin, guest);
    }
}

@RestController
class OrderApi {
    @PreAuthorize("hasAuthority(''order:read'')")
    @GetMapping("/order/list") List<String> list() { return List.of("A", "B"); }

    @PreAuthorize("hasRole(''ADMIN'') or hasAuthority(''order:delete'')")
    @DeleteMapping("/order/{id}") void delete(@PathVariable Long id) { }
}
```

运行结果：admin 两个接口都能访问；guest 只能调 `list`；访问 `delete` 返回 403 而不是 401，因为身份已认证，只是权限不足。

## 完整示例二：真实项目场景

```sql
CREATE TABLE sys_user (id BIGINT PRIMARY KEY, username VARCHAR(64), password VARCHAR(100));
CREATE TABLE sys_role (id BIGINT PRIMARY KEY, code VARCHAR(64));
CREATE TABLE sys_permission (id BIGINT PRIMARY KEY, code VARCHAR(64));
CREATE TABLE sys_user_role (user_id BIGINT, role_id BIGINT, PRIMARY KEY (user_id, role_id));
CREATE TABLE sys_role_permission (role_id BIGINT, permission_id BIGINT,
    PRIMARY KEY (role_id, permission_id));
```

```java
@Service
public class DbUserDetailsService implements UserDetailsService {
    private final UserMapper users;

    @Override
    public UserDetails loadUserByUsername(String name) {
        var u = users.findByUsername(name).orElseThrow();
        List<GrantedAuthority> auths = new ArrayList<>();
        u.getRoles().forEach(r -> {
            auths.add(new SimpleGrantedAuthority("ROLE_" + r.getCode()));
            r.getPermissions().forEach(p -> auths.add(new SimpleGrantedAuthority(p.getCode())));
        });
        return User.withUsername(u.getUsername()).password(u.getPassword())
            .authorities(auths).build();
    }
}
```

与示例一的区别：权限来自数据库而非内存；角色与权限分两级装配；权限码直接作为 `GrantedAuthority`，方法上一句 `hasAuthority` 就能命中。数据权限则在这个基础上再加一层查询条件，不能只靠注解。

## 版本演进与差异对比

| 版本/方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| 4.x | 2013-2019 | `@Secured`、`antMatchers` | 不推荐 |
| 5.6 | 2022 | `@EnableMethodSecurity` 取代 `@EnableGlobalMethodSecurity` | 推荐 |
| 6.0 | 2022 | `requestMatchers`、`AuthorizationManager` | 推荐 |
| 6.5 / Boot 3.5 | 2025 | 表达式与文档统一 | 当前首选 |

新写法用 `@EnableMethodSecurity(prePostEnabled = true)` 加 `@PreAuthorize`，比 `@Secured` 更灵活：能写 `or`、能取参数、能调 Bean。旧写法只能一个个列角色名。

## 常见误区与自测

**误区一：数据库存 ROLE_ADMIN，注解又写 hasRole(ADMIN)。** 错误理解：两边都加前缀。为什么错：`hasRole` 会再补一次，变成 `ROLE_ROLE_ADMIN`。正确理解：库里存 `ADMIN`，或改用 `hasAuthority`。

**误区二：只做接口权限。** 错误理解：URL 挡住就够了。为什么错：横向越权仍能查到别人的数据。正确理解：接口权限加数据权限两层。

**误区三：权限改了不刷新。** 错误理解：改完数据库立即生效。为什么错：令牌或缓存里仍是旧权限。正确理解：主动清缓存，或缩短令牌有效期并加版本号。

**误区四：把权限判断写进 Controller 的 if。** 错误理解：手写判断更灵活。为什么错：分散难审计，容易漏。正确理解：统一用注解或 `AuthorizationManager`。

## 自测/面试问题及简答

**Q1：RBAC 与 ABAC 的区别？** A：RBAC 按角色授权，ABAC 按属性动态判断，后者更细但更复杂。

**Q2：hasRole 与 hasAuthority 的区别？** A：前者自动补 `ROLE_` 前缀，后者按原样比对。

**Q3：为什么权限码建议用冒号分隔？** A：`资源:动作` 语义清晰，便于前缀匹配与前端渲染。

**Q4：数据权限有哪些实现方式？** A：SQL 拼接、MyBatis 拦截器、JPA Specification、数据库行级安全。

**Q5：多角色权限冲突怎么处理？** A：默认取并集，需要拒绝优先时用显式 deny 规则。

**Q6：`@PreAuthorize` 能用在 Controller 上吗？** A：能，类级别与方法级别都支持，方法级别优先。', version = version + 1 WHERE knowledge_point_id = 1532;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：过滤器链、JWT 认证、浏览器同源策略与 CORS、HTTP 状态码。

**概念地图**

```
安全加固清单
├── 传输：HTTPS、HSTS
├── 会话：CSRF、会话固定、Cookie 属性
├── 跨域：CORS 预检与来源白名单
├── 错误：401 与 403 语义、统一 JSON 响应
├── 凭据：BCrypt、DelegatingPasswordEncoder、登录限流
├── 并发：SecurityContext 跨线程传递
└── 暴露面：Actuator、错误页、日志脱敏
```

学完能做什么：逐项排查项目里的安全配置，解释每个开关为什么开或关，并把默认响应改成前端可用的 JSON。

## 一句话理解

生活化类比：小区安保：门禁管进出（认证）、监控留痕（日志）、灭火器防意外（CSRF）、围栏划边界（CORS），少一样都可能在出事时发现晚了。

技术定义：在认证授权之外补齐传输、会话、跨域、错误语义、凭据存储与暴露面控制，避免默认配置带来的隐患。

## 为什么需要它

框架的默认值面向传统服务端渲染：CSRF 默认开、Session 默认存、错误页是 HTML。前后端分离后若不逐项调整，就会出现前端拿不到 JSON 错误、跨域被拦、CSRF 校验误伤等问题。

更危险的是为了跑通而全关：`csrf().disable()`、`allowedOrigins("*")`、`permitAll()` 一起上，接口看似通了，实际把常见攻击面全部打开。

## 核心概念逐个讲

**1. CSRF 何时该关**

是什么：CSRF 利用浏览器自动携带 Cookie 的特性伪造请求。纯令牌、令牌放在请求头且不依赖 Cookie 时没有攻击面；用 Cookie 存会话时不能关。

生活例子：别人拿你的门禁卡复印件去刷，CSRF 就是那张复印件。

代码里：`csrf(c -> c.disable())` 只在前端把令牌放 `Authorization` 头时使用。

**2. CORS 预检**

是什么：跨域的非简单请求先发 `OPTIONS` 预检，服务端返回允许的来源、方法、头；实际请求再校验一次。`allowCredentials(true)` 时来源不能是 `*`。

生活例子：访客先登记，前台确认名单后才放行。

代码里：`CorsConfigurationSource` 注册路径，`CorsFilter` 排在安全链最前。

**3. 401 与 403**

是什么：401 表示没认证或凭据失效，应带 `WWW-Authenticate`；403 表示身份有效但无权限。前端据此决定跳登录页还是提示无权限。

生活例子：没带工牌进不了楼是 401，有工牌进不了机房是 403。

代码里：`AuthenticationEntryPoint` 与 `AccessDeniedHandler` 分别产出。

**4. 密码编码器**

是什么：用自适应哈希存储密码，`DelegatingPasswordEncoder` 会在密文前加 `{bcrypt}` 前缀，便于平滑迁移算法。

生活例子：保险箱钥匙不能是通用模具。

代码里：`PasswordEncoderFactories.createDelegatingPasswordEncoder()`，禁止 `NoOpPasswordEncoder`。

**5. SecurityContext 跨线程**

是什么：上下文存在 ThreadLocal，异步任务或线程池里取不到当前用户，需要用装饰器包装执行器或显式传递。

生活例子：换了一个窗口办事，资料没带过去。

代码里：`new DelegatingSecurityContextExecutor(pool)`。

**6. 会话固定与 Cookie 属性**

是什么：登录后更换 Session ID 防会话固定；Cookie 加 `HttpOnly`、`Secure`、`SameSite` 降低被窃取风险。

生活例子：入住时换一张新房卡，旧卡立即失效。

代码里：`sessionFixation(f -> f.migrateSession())`，`server.servlet.session.cookie.*` 配置属性。

## 它是怎么工作的

1. 浏览器先发 OPTIONS 预检，`CorsFilter` 返回允许策略。
2. 正式请求进入 CSRF 校验，纯令牌场景跳过。
3. 认证过滤器验签并写入上下文。
4. 授权过滤器裁决，失败交给异常翻译过滤器。
5. 异常翻译过滤器按类型调用入口点或拒绝处理器，输出统一 JSON。

```
OPTIONS /api/order  → CorsFilter 返回允许头
  ▼
POST /api/order
  ▼
CsrfFilter（按配置跳过）
  ▼
JwtAuthFilter（验签，写上下文）
  ▼
AuthorizationFilter
  ├─ 未认证 → AuthenticationEntryPoint → 401 JSON
  └─ 无权限 → AccessDeniedHandler → 403 JSON
```

## 完整示例一：最小可运行

```java
@Bean SecurityFilterChain chain(HttpSecurity http, JwtFilter jwt) throws Exception {
    return http
        .cors(Customizer.withDefaults())
        .csrf(c -> c.disable())
        .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
        .authorizeHttpRequests(a -> a
            .requestMatchers("/api/auth/**").permitAll()
            .anyRequest().authenticated())
        .exceptionHandling(e -> e
            .authenticationEntryPoint((q, r, x) -> json(r, 401, "UNAUTHORIZED"))
            .accessDeniedHandler((q, r, x) -> json(r, 403, "FORBIDDEN")))
        .addFilterBefore(jwt, UsernamePasswordAuthenticationFilter.class)
        .build();
}

static void json(HttpServletResponse r, int status, String code) throws IOException {
    r.setStatus(status);
    r.setContentType("application/json;charset=UTF-8");
    r.getWriter().write(new ObjectMapper().writeValueAsString(Map.of("code", code)));
}
```

运行结果：不带令牌访问返回 401 加 JSON 体；带令牌但权限不足返回 403；前端根据 `code` 字段决定跳登录还是提示无权限。

## 完整示例二：真实项目场景

```java
@Bean CorsConfigurationSource cors() {
    var c = new CorsConfiguration();
    c.setAllowedOrigins(List.of("https://app.example.com"));
    c.setAllowedMethods(List.of("GET", "POST", "PUT", "DELETE"));
    c.setAllowedHeaders(List.of("Authorization", "Content-Type"));
    c.setAllowCredentials(true);
    c.setMaxAge(3600L);
    var src = new UrlBasedCorsConfigurationSource();
    src.registerCorsConfiguration("/**", c);
    return src;
}

@Bean PasswordEncoder pe() {
    return PasswordEncoderFactories.createDelegatingPasswordEncoder();
}

@Bean Executor secureExecutor() {
    return new DelegatingSecurityContextExecutor(Executors.newFixedThreadPool(8));
}

@Bean @Order(1)
SecurityFilterChain actuator(HttpSecurity http) throws Exception {
    return http.securityMatcher("/actuator/**")
        .csrf(c -> c.disable())
        .authorizeHttpRequests(a -> a
            .requestMatchers("/actuator/health").permitAll()
            .anyRequest().hasRole("ACTUATOR"))
        .httpBasic(Customizer.withDefaults())
        .build();
}
```

与示例一的区别：来源精确到域名且允许凭据；密码编码器带迁移前缀；异步线程池包装后仍能取到用户；Actuator 单独一条链，只放行健康检查，其余要求专用角色。上线前还要核对响应头是否含 HSTS，日志是否打印了令牌与密码。

## 版本演进与差异对比

| 版本/方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| 5.x | 2018-2021 | `WebSecurityConfigurerAdapter`，默认表单登录与 Session | 不推荐 |
| 6.0 | 2022 | `AuthorizationFilter` 取代旧拦截器，配置全面 Lambda 化 | 推荐 |
| 6.1 | 2023 | 授权规则支持 `AuthorizationManager` 组合，`requestMatchers` 增强 | 推荐 |
| 6.5 / Boot 3.5 | 2025 | 默认安全响应头更严格，文档统一 | 当前首选 |

新版本的默认值更安全，但不会替你决定业务语义：401 与 403 的区分、CORS 白名单、密码算法迁移仍需显式配置。

## 常见误区与自测

**误区一：关掉 CSRF 就万事大吉。** 错误理解：JWT 项目一律 `disable()`。为什么错：若同时用 Cookie 存会话，攻击面仍在。正确理解：确认令牌不依赖 Cookie 后再关。

**误区二：CORS 允许所有来源加凭据。** 错误理解：`allowedOrigins("*")` 配 `allowCredentials(true)`。为什么错：浏览器会直接拒绝，且等于放弃来源约束。正确理解：精确列出来源或使用可校验的模式。

**误区三：密码用 MD5 加盐就够。** 错误理解：加盐哈希无法破解。为什么错：MD5 太快，GPU 可高速撞库。正确理解：BCrypt 或 Argon2，并设置合理强度。

**误区四：只在网关鉴权。** 错误理解：内网服务不用再校验。为什么错：内网横向移动后接口全裸。正确理解：每个服务都做验签与授权。

## 自测/面试问题及简答

**Q1：什么时候可以安全关闭 CSRF？** A：令牌只放请求头、不依赖浏览器自动携带的凭据时。

**Q2：为什么预检请求不经过认证也要能通过？** A：预检不带凭据，必须在认证前由 `CorsFilter` 处理。

**Q3：401 响应应该带什么头？** A：`WWW-Authenticate`，指明认证方案。

**Q4：DelegatingPasswordEncoder 的好处？** A：密文自带算法前缀，可渐进升级而不用强制全员改密。

**Q5：异步任务里怎么拿当前用户？** A：用 `DelegatingSecurityContextExecutor` 包装线程池，或显式传参。

**Q6：Actuator 怎么保护？** A：单独一条链限制角色，只暴露 health，其余走内网或关闭。', version = version + 1 WHERE knowledge_point_id = 1533;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：过滤器链、JWT、RBAC 权限模型、Spring Boot 自动装配。

**概念地图**

```
三框架选型
├── Spring Security：Filter 链 + SecurityContext，Spring 生态原生
├── Sa-Token：轻量，StpUtil + 注解，Session 与 Token 双模
├── Shiro：Subject / Realm / Filter，存量项目常见
├── 维度：学习成本、功能完整度、生态、迁移成本
└── 结论：新 Spring 项目优先 Security，小团队快速交付可考虑 Sa-Token
```

学完能做什么：说清三者抽象差异，按团队与项目规模给出选型理由，并估算迁移成本。

## 一句话理解

生活化类比：Security 是整套楼宇自控系统，功能全但要先学图纸；Sa-Token 是智能门锁，装上就能用；Shiro 是结实的老式门禁，够用但配件更新慢。

技术定义：三者都解决认证与授权，差别在抽象层次与生态绑定：Security 用过滤器链与上下文，Sa-Token 用全局工具类与注解，Shiro 用 Subject 与 Realm。

## 为什么需要它

安全框架一旦选错，后续每次加权限、接第三方登录、做多端会话都要跟框架较劲；中途更换意味着认证入口、权限装配、异常响应全部重写。

国内团队常见纠结点是：Security 文档厚、概念多；Sa-Token 上手快但担心撑不住；Shiro 熟悉但项目活跃度存疑。把差异摊开对比，比凭印象拍板更可靠。

## 核心概念逐个讲

**1. 抽象模型**

是什么：Security 的核心是 `SecurityFilterChain` 与 `SecurityContext`；Sa-Token 的核心是 `StpUtil` 与拦截器；Shiro 的核心是 `Subject`、`Realm`、`FilterChainDefinition`。

生活例子：同一栋楼，三家安防公司的布线方式不同。

代码里：Security 通过 `@Bean` 配链，Sa-Token 通过 `SaInterceptor` 注册拦截，Shiro 通过 `ShiroFilterFactoryBean` 注册路径规则。

**2. 认证方式**

是什么：三者都支持表单、令牌、验证码、多端登录。Security 需要自己拼 JWT 过滤器；Sa-Token 内置 token 生成与续期；Shiro 需要自定义 Realm。

生活例子：都支持刷卡，但有的自带制卡机。

代码里：Sa-Token 一行 `StpUtil.login(id)` 完成登录并写令牌。

**3. 授权模型**

是什么：Security 用 `GrantedAuthority` 加 `@PreAuthorize`；Sa-Token 用 `@SaCheckPermission` 与 `StpInterface` 提供权限；Shiro 用 `@RequiresPermissions` 与 Realm 装配。

生活例子：权限清单的写法不同，判断逻辑一致。

代码里：Spring 侧 `hasAuthority("order:read")` 对应 Sa-Token 的 `@SaCheckPermission("order:read")`。

**4. 会话与令牌**

是什么：Security 的 Session 与无状态需要显式配置；Sa-Token 把会话抽象成 `SaSession`，支持分布式与同端互斥；Shiro 默认基于 Session。

生活例子：有的系统自带储物柜，有的要另买。

代码里：Sa-Token 配置 `token-style`、`timeout`、`is-concurrent` 即可。

**5. 生态与规范**

是什么：Security 覆盖 OAuth2、OIDC、SAML、方法级安全、测试支持，是 Spring 官方项目；Sa-Token 生态偏国内 Web 场景；Shiro 生态稳定但新特性少。

生活例子：连锁品牌与本地服务商，覆盖范围不同。

代码里：接 OIDC 单点登录时，Security 有现成配置，另两者需自行实现或找插件。

**6. 迁移成本**

是什么：三者抽象不同，迁移等于重写认证入口、权限装配、异常响应与前端约定，不是改几行配置。

生活例子：换门禁系统要重新发卡、重录名单。

代码里：从 Shiro 迁到 Security，`Realm`、`FilterChainDefinition`、注解都要替换。

## 它是怎么工作的

1. Security：请求进入 `DelegatingFilterProxy`，匹配链，认证过滤器写上下文，授权过滤器裁决。
2. Sa-Token：请求进入 `SaInterceptor`，从 Header 或 Cookie 取 token，查会话，执行注解校验。
3. Shiro：请求进入 `ShiroFilter`，按路径匹配 anon、authc、roles 等过滤器，再进 `Subject` 校验。
4. 三者都在进入业务代码前完成身份确认与权限判断。
5. 差异在于扩展点：Security 用过滤器与 `AuthorizationManager`，Sa-Token 用拦截器与注解，Shiro 用过滤器链与 Realm。

```
Security：Filter 链 → SecurityContext → AuthorizationFilter
Sa-Token：SaInterceptor → StpUtil.getLoginId → 注解切面
Shiro：ShiroFilter → Subject.login → RequiresPermissions
```

## 完整示例一：最小可运行

Sa-Token：

```java
@Configuration
public class SaConfig implements WebMvcConfigurer {
    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(new SaInterceptor(h -> StpUtil.checkLogin()))
            .addPathPatterns("/**").excludePathPatterns("/login");
    }
}

// 登录与校验
StpUtil.login(userId);
@SaCheckPermission("order:read")
@GetMapping("/order/list") List<String> list() { return List.of("A"); }
```

Shiro：

```java
@Bean ShiroFilterFactoryBean shiro(SecurityManager sm) {
    var f = new ShiroFilterFactoryBean();
    f.setSecurityManager(sm);
    f.setFilterChainDefinitionMap(Map.of(
        "/login", "anon",
        "/admin/**", "roles[admin]",
        "/**", "authc"));
    return f;
}
```

Spring Security 即前几张卡的 `SecurityFilterChain` 写法。三者达到的效果相同：未登录跳登录，无权限拒绝。

## 完整示例二：真实项目场景

需求：删除订单需要 `order:delete` 权限，且只能删自己的订单。

```java
// Spring Security
@PreAuthorize("hasAuthority(''order:delete'') and @orderAuth.isOwner(#id, authentication.name)")
@DeleteMapping("/order/{id}") void delete(@PathVariable Long id) { }

// Sa-Token
@SaCheckPermission("order:delete")
@DeleteMapping("/order/{id}")
void delete(@PathVariable Long id) {
    StpUtil.checkPermission("order:delete");
    if (!orderService.isOwner(id, StpUtil.getLoginIdAsLong()))
        throw new SaTokenException("无权操作他人订单");
}

// Shiro
@RequiresPermissions("order:delete")
@DeleteMapping("/order/{id}") void delete(@PathVariable Long id) { }
```

与示例一的区别：都加了数据归属判断，但只有 Security 能把归属校验写进表达式由框架统一拦截；Sa-Token 需要在方法体手写，Shiro 需要自定义注解或切面。业务越复杂，统一拦截的价值越大。

## 版本演进与差异对比

| 框架 | 起始时间 | 当前状态 | 适合场景 |
|---|---|---|---|
| Shiro | 2003 | 仍在维护安全版本，特性更新慢 | 存量项目、非 Spring 技术栈 |
| Spring Security | 2004 | 6.5，Boot 默认集成，规范覆盖最全 | 新 Spring 项目首选 |
| Sa-Token | 2020 | 活跃，中文文档完善，插件较多 | 中小项目、快速交付、多端登录 |

选型建议：团队已用 Spring 且需要 OAuth2、方法级安全、测试支持时选 Security；交付周期紧、只需登录与权限注解时选 Sa-Token；老项目稳定运行则不必迁移，按需加固即可。

## 常见误区与自测

**误区一：Sa-Token 只能做小项目。** 错误理解：没有 OAuth2 就不能上生产。为什么错：它支持分布式会话、SSO、多端互斥，很多中型系统在用。正确理解：按功能覆盖与团队能力选，而不是按体量贴标签。

**误区二：Shiro 已停止维护。** 错误理解：不再发布版本所以不能用。为什么错：仍有安全版本发布。正确理解：新项目不必首选，存量项目无需恐慌性迁移。

**误区三：用 Security 就必须上 OAuth2。** 错误理解：配置复杂等于必须全家桶。为什么错：单体项目几条链加 JWT 过滤器足够。正确理解：按需启用模块，别为不存在的场景买单。

**误区四：换框架只改配置。** 错误理解：注解名替换一下即可。为什么错：认证入口、权限装配、异常响应、前端约定都不同。正确理解：按重写评估工作量，并安排并行验证。

## 自测/面试问题及简答

**Q1：三者最本质的差异是什么？** A：抽象模型与生态绑定，Security 过滤器链、Sa-Token 工具类与拦截器、Shiro Subject 与 Realm。

**Q2：什么情况下优先选 Sa-Token？** A：中小项目、交付周期紧、团队不熟 Security 且不需要复杂 OAuth2。

**Q3：Security 的学习成本高在哪？** A：过滤器顺序、多链匹配、上下文生命周期，理解后配置反而更可控。

**Q4：老项目用 Shiro，要迁移吗？** A：没有明显安全或功能缺口就不迁，补齐密码算法与权限校验即可。

**Q5：多端登录三者都支持吗？** A：都支持，Sa-Token 内置同端互斥与多端并存配置，Security 需自建会话表。

**Q6：如何做权限数据缓存？** A：Security 缓存在 `UserDetailsService` 或令牌里，Sa-Token 用 `StpInterface` 加缓存，Shiro 在 Realm 中缓存。', version = version + 1 WHERE knowledge_point_id = 1534;

