-- V25: 新增领域 79（Spring Security 认证授权），Java 后端必学的安全基础
INSERT INTO knowledge_domain (id, name, tech_stack, sort_order) VALUES
(79, 'Spring Security 与认证授权', 'java', 79);

INSERT INTO knowledge_point (id, domain_id, parent_id, name, difficulty, frequency, description) VALUES
(1528, 79, 0, 'Spring Security 核心过滤器链架构', 4, 5, 'SecurityFilterChain、FilterRegistrationBean、认证与授权流程'),
(1529, 79, 0, 'JWT 令牌签名、解析与续期', 4, 5, 'HS256/RS256 签名、JWT 工具库、Access+Refresh Token 双令牌方案'),
(1530, 79, 0, 'Spring Security + JWT 完整实战', 5, 5, '无状态认证、登录接口、Token 过滤器、权限注解'),
(1531, 79, 0, 'OAuth2 授权码模式与第三方登录', 5, 4, '四种授权模式、授权码流程、Google/GitHub/微信登录集成'),
(1532, 79, 0, 'RBAC 权限模型与 Spring Security 实现', 4, 4, '用户-角色-权限三层模型、@PreAuthorize、数据权限'),
(1533, 79, 0, 'Spring Security 常见坑与安全加固', 4, 4, 'CSRF/CORS/会话固定/密码加密/防重放攻击'),
(1534, 79, 0, 'Sa-Token vs Spring Security vs Shiro 对比', 3, 3, '国内常用安全框架选型、特性差异、迁移成本');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1528, 'Spring Security 核心过滤器链', '## 工作原理
Spring Security 本质是一条 Servlet Filter 链，**每个 HTTP 请求依次经过链上所有过滤器**，最终到达 Controller。过滤器链的顺序和每个过滤器的作用由 SecurityFilterChain 配置决定。
```
请求 → DisableEncodeUrlFilter → WebAsyncManagerIntegrationFilter → SecurityContextPersistenceFilter
     → HeaderWriterFilter → CorsFilter → CsrfFilter → LogoutFilter
     → UsernamePasswordAuthenticationFilter（表单登录）→ FilterSecurityInterceptor
     → Controller
```

## 三种配置方式（Spring Boot 3.x）
```java
// 方式 1：SecurityFilterChain Bean（推荐，Spring Security 5.4+）
@Configuration
public class SecurityConfig {

    @Bean
    public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
        http
            .authorizeHttpRequests(auth -> auth
                .requestMatchers("/public/**", "/login", "/register").permitAll()
                .requestMatchers("/admin/**").hasRole("ADMIN")
                .anyRequest().authenticated()
            )
            .formLogin(form -> form.permitAll())
            .csrf(csrf -> csrf.disable())  // JWT 无状态可以关
            .cors(Customizer.withDefaults());
        return http.build();
    }
}

// 方式 2：WebSecurityConfigurerAdapter（已废弃，不推荐新代码使用）
// 方式 3：多个 SecurityFilterChain，用 @Order 排序
```

## 认证 vs 授权
- **认证（Authentication）**：你是谁？即登录校验用户名密码。
- **授权（Authorization）**：你能做什么？即判断这个用户能不能访问这个接口。
Spring Security 把认证信息存在 SecurityContext 里，放在 ThreadLocal 中，整个请求生命周期都能获取。
```java
Authentication auth = SecurityContextHolder.getContext().getAuthentication();
String username = auth.getName();                 // 当前登录用户名
Collection<? extends GrantedAuthority> authorities = auth.getAuthorities();  // 权限/角色列表
```

## UserDetails 接口
Spring Security 要求实现 UserDetails 来封装用户信息：
```java
public class SecurityUser implements UserDetails {
    private final User user;  // 你的业务实体

    @Override
    public Collection<? extends GrantedAuthority> getAuthorities() {
        // 返回用户的角色和权限，如 [ROLE_USER, ROLE_ADMIN, order:create, order:delete]
        return user.getRoles().stream()
            .map(r -> new SimpleGrantedAuthority("ROLE_" + r.getName()))
            .toList();
    }

    @Override public String getPassword() { return user.getPassword(); }
    @Override public String getUsername() { return user.getUsername(); }
    // isAccountNonExpired、isAccountNonLocked、isCredentialsNonExpired、isEnabled...
}
```

## 面试易错点
1. SecurityFilterChain 配置中 `.permitAll()` 只放行公开访问，但**请求仍然会经过过滤器链**——只是不会被拦截。如果你想让某些 URL 完全不进 Security 过滤器，用 `WebSecurityCustomizer`。
2. Spring Security 过滤器默认顺序是固定的，自定义 Filter 用 `addFilterBefore/After` 指定位置。
3. `hasRole("ADMIN")` 会自动加 ROLE_ 前缀，所以数据库里存 ADMIN 就行，但 `hasAuthority("ROLE_ADMIN")` 要自己写前缀。别搞混。', 'Spring Security 6.5 官方文档、阿里云 Spring Security 实战、华为云认证授权指南'),

(1529, 'JWT：签名、解析与续期的完整方案', '## JWT 结构
JWT 由三部分组成，用 `.` 分隔，均为 Base64 编码：
```
Header.Payload.Signature

Header: {"alg": "HS256", "typ": "JWT"}
Payload: {"sub": "user123", "iat": 1700000000, "exp": 1700003600, "roles": ["ADMIN"]}
Signature: HMACSHA256(base64(header) + "." + base64(payload), secret)
```

## 签名算法对比
| 算法 | 类型 | 密钥 | 优点 | 缺点 |
|---|---|---|---|---|
| HS256/HS384/HS512 | 对称加密 | 同一个 secret 签名和验签 | 速度快、实现简单 | Secret 必须保密，分布式多实例要共享 |
| RS256/RS384/RS512 | 非对称加密 | 私钥签、公钥验 | 公钥可以公开给验证方 | 签名慢、密钥管理复杂 |
| ES256/ES512 | ECDSA | 椭圆曲线私钥签、公钥验 | 比 RSA 更快、密钥更短 | 实现略复杂 |

**Java 后端从 HS256 起步**——简单够用，将来升级 RS256 也不难。

## Java 库选型
| 库 | 维护状态 | 特点 |
|---|---|---|
| **jjwt** | 活跃 | Spring 官方推荐、API 简洁、支持 HS/RS/ES |
| **nimbus-jose-jwt** | 活跃 | 功能最全、OAuth2 规范实现、大厂常用 |
| **java-jwt（Auth0）** | 活跃 | Auth0 出品、API 简洁 |

推荐 jjwt，Spring Boot 3.x 官方依赖里已经包含。

## 双令牌方案（Access Token + Refresh Token）
```
登录成功后：
├── Access Token（短有效期，30分钟-2小时）→ 放 Authorization Header 每次请求携带
└── Refresh Token（长有效期，7-30天）→ 只在刷新时用，存 Redis 做版本管理

刷新流程：
客户端 → POST /refresh-token {refreshToken} → 服务端
  ├─ 校验 Refresh Token 是否合法、是否在 Redis 中
  ├─ 生成新的 Access Token + 新的 Refresh Token（Refresh Token 轮换）
  └─ 返回给客户端，客户端更新本地两个 Token
```

## jjwt 使用示例
```xml
<dependency>
    <groupId>io.jsonwebtoken</groupId>
    <artifactId>jjwt-api</artifactId>
    <version>0.12.6</version>
</dependency>
```

```java
@Component
public class JwtUtil {
    @Value("${jwt.secret}")
    private String secret;
    @Value("${jwt.access-expire}")
    private long accessExpire;  // 毫秒
    @Value("${jwt.refresh-expire}")
    private long refreshExpire;

    public String generateAccessToken(String username, List<String> roles) {
        return Jwts.builder()
            .subject(username)
            .claim("roles", roles)
            .issuedAt(new Date())
            .expiration(new Date(System.currentTimeMillis() + accessExpire))
            .signWith(Keys.hmacShaKeyFor(secret.getBytes()), Jwts.SIG.HS256)
            .compact();
    }

    public Claims parse(String token) {
        return Jwts.parser()
            .verifyWith(Keys.hmacShaKeyFor(secret.getBytes()))
            .build()
            .parseSignedClaims(token)
            .getPayload();
    }
}
```

## 面试易错点
1. JWT **Payload 部分是 Base64 编码的，不是加密**——不要把密码、身份证号、手机号等敏感信息放 Payload 里。
2. HS256 的 secret 长度至少 256 位（32 字节），太短会被暴力破解。
3. Refresh Token **必须轮换**——每次刷新后旧的 Refresh Token 立即失效（Redis 里存版本号对比），否则被盗用后可以无限续期。
4. JWT 无状态的代价是**无法主动失效**——要踢掉一个已登录用户，只能用黑名单（Redis 存失效 Token）或在 Payload 里加版本号（用户改密码时版本号 +1，旧 Token 全部无效）。', 'Spring Security OAuth2 JWT 文档、jjwt GitHub、Auth0 JWT 最佳实践'),

(1530, 'Spring Security + JWT 完整实战', '## 核心思路：无状态认证
传统 Session 认证：登录后 Session 存服务器内存，客户端只带 Session ID。JWT 无状态认证：登录后签一个 Token 返回客户端，客户端每次请求带这个 Token，服务端**不存会话**（stateless）。好处：服务端可以无限水平扩展，不用 Session 共享。

## 完整实现步骤
### Step 1：SecurityConfig 配置
```java
@Configuration
@EnableWebSecurity
@EnableMethodSecurity  // 开启 @PreAuthorize
public class SecurityConfig {

    private final JwtAuthFilter jwtAuthFilter;
    private final UserDetailsService userDetailsService;

    @Bean
    public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
        http
            // 无状态必须关 CSRF（没有 Session 就没有 CSRF 攻击面）
            .csrf(csrf -> csrf.disable())
            // CORS 跨域配置
            .cors(Customizer.withDefaults())
            // Session 策略设为无状态
            .sessionManagement(sess -> sess.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(auth -> auth
                .requestMatchers("/api/auth/**").permitAll()    // 登录/注册/刷新 Token 放行
                .requestMatchers("/api/admin/**").hasRole("ADMIN")
                .anyRequest().authenticated()
            )
            // 密码加密器
            .authenticationProvider(authenticationProvider())
            // JWT 过滤器插在 UsernamePasswordAuthenticationFilter 之前
            .addFilterBefore(jwtAuthFilter, UsernamePasswordAuthenticationFilter.class);
        return http.build();
    }

    @Bean
    public AuthenticationProvider authenticationProvider() {
        DaoAuthenticationProvider provider = new DaoAuthenticationProvider();
        provider.setUserDetailsService(userDetailsService);
        provider.setPasswordEncoder(passwordEncoder());
        return provider;
    }

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }
}
```

### Step 2：JwtAuthFilter 自定义过滤器
```java
@Component
public class JwtAuthFilter extends OncePerRequestFilter {
    private final JwtUtil jwtUtil;

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                    HttpServletResponse response,
                                    FilterChain filterChain) throws ServletException, IOException {
        String token = extractToken(request);
        if (token != null && jwtUtil.validate(token)) {
            Claims claims = jwtUtil.parse(token);
            String username = claims.getSubject();
            @SuppressWarnings("unchecked")
            List<String> roles = claims.get("roles", List.class);

            // 构建 Authentication 放入 SecurityContext
            List<GrantedAuthority> authorities = roles.stream()
                .map(r -> new SimpleGrantedAuthority("ROLE_" + r))
                .toList();
            UsernamePasswordAuthenticationToken auth = new UsernamePasswordAuthenticationToken(
                username, null, authorities
            );
            SecurityContextHolder.getContext().setAuthentication(auth);
        }
        filterChain.doFilter(request, response);
    }

    private String extractToken(HttpServletRequest request) {
        String header = request.getHeader("Authorization");
        if (header != null && header.startsWith("Bearer ")) {
            return header.substring(7);
        }
        return null;
    }
}
```

### Step 3：登录接口
```java
@RestController
@RequestMapping("/api/auth")
public class AuthController {
    private final AuthenticationManager authenticationManager;
    private final JwtUtil jwtUtil;
    private final UserService userService;

    @PostMapping("/login")
    public Map<String, String> login(@RequestBody LoginRequest req) {
        Authentication auth = authenticationManager.authenticate(
            new UsernamePasswordAuthenticationToken(req.username(), req.password())
        );
        // 校验通过，签 Token
        User user = (User) auth.getPrincipal();
        String accessToken = jwtUtil.generateAccessToken(user.getUsername(), user.getRoleNames());
        String refreshToken = jwtUtil.generateRefreshToken(user.getUsername());
        return Map.of("accessToken", accessToken, "refreshToken", refreshToken);
    }
}
```

### Step 4：方法级权限注解
```java
@RestController
@RequestMapping("/api/order")
public class OrderController {

    @PostMapping
    @PreAuthorize("hasRole(''USER'')")        // 角色
    public Order create(@RequestBody OrderCreateRequest req) { ... }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasAuthority(''order:delete'')")  // 细粒度权限
    public void delete(@PathVariable Long id) { ... }

    @GetMapping("/{id}")
    @PreAuthorize("@orderSecurity.canView(#id, authentication)")  // SpEL 表达式调用自定义 Bean
    public Order get(@PathVariable Long id) { ... }
}
```

## 面试易错点
1. `authenticationManager.authenticate()` 要通过 Provider 认证，BCrypt 加密器必须和注册时用的一致——密码存用 BCryptEncoder，登录校验也要用 BCryptEncoder。
2. JWT 过滤器必须设置 SecurityContext，否则后面的 Controller 拿不到当前用户。
3. 无状态 Session 策略与 JWT 过滤器缺一不可——只关 CSRF 不配 Session 策略，Spring Security 默认还会创建 Session。
4. `@EnableMethodSecurity` 要加，否则 `@PreAuthorize` 不生效。', 'Spring Security 6 JWT 完整示例、阿里云 Spring Security 实战、掘金 Spring Security + JWT 全流程'),

(1531, 'OAuth2：授权码模式与第三方登录', '## OAuth2 四种授权模式
| 模式 | 适用场景 | 安全等级 | 流程 |
|---|---|---|---|
| **授权码（Authorization Code）** | 有后端的 Web 应用 | 最高 | 最常用，Spring Security 默认 |
| **客户端凭证（Client Credentials）** | 服务间调用（无用户） | 高 | 机器对机器，不用用户授权 |
| **密码（Password）** | 遗留系统 | 低 | 不推荐，新应用别用 |
| **隐式（Implicit）** | 纯前端 SPA（已废弃） | 低 | OAuth2.1 已移除 |

## 授权码模式流程（最常用）
```
用户          前端(B)        后端(A)          OAuth2 服务端(C)
 │ ①点“用GitHub登录”
 │──────────────>│
 │               │ ②重定向到 C
 │<──────────────│
 │ ③用户登录并授权
 │──────────────────────────────────────────>│
 │ ④携带一次性授权码 code 回调前端/后端
 │<──────────────────────────────────────────│
 │               │            │ ⑤带 code 换 token
 │               │            │─────────────>│
 │               │            │ ⑥返回 access_token
 │               │            │<─────────────│
 │ ⑦带 token 访问资源
 │──────────────>│───────────>│──>业务逻辑───>│
```
关键点：**code 只能用一次、有效期很短（约 5 分钟）**，防止被窃取后长期使用。

## Spring Security 集成第三方登录
```xml
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-oauth2-client</artifactId>
</dependency>
```

```yaml
# application.yml 配置 GitHub 登录
spring.security.oauth2.client.registration.github:
  client-id: gho_xxxxxxxxxxxx
  client-secret: xxxxxxxxxxxxxxxx
  scope: user:email,read:user
  redirect-uri: "{baseUrl}/login/oauth2/code/github"

spring.security.oauth2.client.provider.github:
  authorization-uri: https://github.com/login/oauth/authorize
  token-uri: https://github.com/login/oauth/access_token
  user-info-uri: https://api.github.com/user
  user-name-attribute: login
```

```java
@Bean
public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
    http
        .oauth2Login(oauth2 -> oauth2
            .loginPage("/login")
            .defaultSuccessUrl("/home", true)
            .userInfoEndpoint(userInfo -> userInfo
                .userService(customOauth2UserService())  // 自定义用户信息处理
            )
        );
    return http.build();
}
```

## 微信/钉钉企业内部应用登录
原理与 GitHub 登录完全一样，都是 OAuth2 授权码模式——只把 authorization-uri/token-uri/user-info-uri 换成微信/钉钉的地址。Spring Security 的抽象能统一处理。

## 面试易错点
1. 授权码模式的 code **必须由后端去换 token**，不能让前端拿到 token——token 暴露给前端就不叫安全了。
2. OAuth2 不是“登录协议”——它是“授权协议”。用 OAuth2 做登录（OpenID Connect 扩展了 OAuth2）。面试别说“OAuth2 就是 SSO 登录”。
3. 密码模式（ROPC）已被 OAuth2.1 废弃，不要再推荐新项目使用。
4. Spring Security 的 `oauth2-client` 与 `oauth2-resource-server` 是两个不同的 starter——接第三方登录用 client，自己是资源服务器用 resource-server。', 'Spring Security OAuth2 文档、GitHub OAuth Apps 文档、微信开放平台文档'),

(1532, 'RBAC 权限模型与 Spring Security 实现', '## RBAC 三层模型
**User → Role → Permission**
- 用户（User）：具体的人。
- 角色（Role）：权限的集合（如 ADMIN、USER、GUEST）。
- 权限（Permission）：具体的操作（如 order:create、order:delete、user:manage）。
每个用户可以有多个角色，每个角色可以有多个权限。判断一个用户能不能做一件事：先看他的角色有没有这个权限。

## 数据库表设计（最简版）
```sql
user (id, username, password, ...)
role (id, name, description)
permission (id, code, description)
user_role (user_id, role_id)
role_permission (role_id, permission_id)
```

## Spring Security 实现
### UserDetailsService 从 DB 加载
```java
@Service
public class CustomUserDetailsService implements UserDetailsService {

    @Override
    public UserDetails loadUserByUsername(String username) throws UsernameNotFoundException {
        User user = userRepository.findByUsername(username)
            .orElseThrow(() -> new UsernameNotFoundException("用户不存在"));

        // 查用户的所有权限（经 user_role + role_permission JOIN）
        List<String> permissions = permissionRepository.findByUserId(user.getId());

        Collection<GrantedAuthority> authorities = permissions.stream()
            .map(p -> new SimpleGrantedAuthority(p))  // 权限名直接作为 Authority
            .collect(Collectors.toList());

        // 角色也要加入
        List<String> roles = roleRepository.findByUserId(user.getId());
        roles.forEach(r -> authorities.add(new SimpleGrantedAuthority("ROLE_" + r)));

        return new SecurityUser(user, authorities);
    }
}
```

### Controller 层权限控制
```java
// 粗粒度：角色
@PreAuthorize("hasRole(''ADMIN'')")

// 细粒度：权限（推荐）
@PreAuthorize("hasAuthority(''order:create'')")

// 多权限 AND/OR
@PreAuthorize("hasAuthority(''order:update'') or hasAuthority(''order:delete'')")

// 数据权限：只能看自己的订单
@PreAuthorize("#order.userId == authentication.name")

// 自定义权限判断
@PreAuthorize("@permissionService.canAccess(#resourceId, ''VIEW'', authentication)")
```

## 数据权限的实现
接口级权限（能不能调用这个接口）用 `@PreAuthorize` 就够了；**数据级权限**（能不能看到这条数据）需要额外处理：
```java
// 方式 1：Repository 层加条件
public List<Order> findByUser(Long userId) {
    SecurityUser current = (SecurityUser) SecurityContextHolder.getContext()
        .getAuthentication().getPrincipal();
    if (current.hasRole("ADMIN")) {
        return jpaRepository.findAll();  // 管理员看全部
    }
    return jpaRepository.findByUserId(current.getId());  // 普通用户只看自己的
}

// 方式 2：MyBatis 拦截器自动拼条件
// 方式 3：Spring Data JPA + @Query + Security SpEL
```

## 面试易错点
1. 角色和权限都用 GrantedAuthority 表示，约定角色加 ROLE_ 前缀、权限不加。`hasRole` 自动加前缀，`hasAuthority` 不自动加。
2. 权限代码用**资源:操作**格式（order:create、user:delete），面试说的时候显得专业。
3. 数据权限比接口权限复杂一个量级——不要只做接口级权限，生产环境几乎都需要数据权限。
4. Spring Security 的权限判断是基于字符串匹配，不是基于数据库——Permission 表存在但 UserDetails 没加载到，等于没生效。每次改了角色权限要注意刷新缓存。', 'Spring Security @PreAuthorize 文档、阿里云 RBAC 实战、掘金数据权限实践'),

(1533, 'Spring Security 常见坑与安全加固', '## 坑 1：密码明文存储
**绝对禁止**明文存密码。生产环境用 BCrypt 加密：
```java
// 注册时
BCryptPasswordEncoder encoder = new BCryptPasswordEncoder();
String hashed = encoder.encode("user_password_123");
user.setPassword(hashed);
userRepository.save(user);

// Spring Security 自动用同一个 encoder 校验
```
BCrypt 自带盐值、可调节 cost factor（越慢越安全），是业界标准。**MD5/SHA-1/SHA-256 都不安全**——彩虹表攻击可秒破。

## 坑 2：忘记关 CSRF
JWT 无状态场景下忘记关 CSRF，所有 POST 请求都会被 Spring Security 拒绝。加上 `.csrf(csrf -> csrf.disable())`。但**Session 认证场景必须开 CSRF**。

## 坑 3：CORS 配置不当
JWT + 前后端分离如果 CORS 没配好，浏览器会拦截请求：
```java
@Bean
public CorsConfigurationSource corsConfigurationSource() {
    CorsConfiguration config = new CorsConfiguration();
    config.setAllowedOriginPatterns(List.of("https://yourdomain.com"));
    config.setAllowedMethods(List.of("GET", "POST", "PUT", "DELETE"));
    config.setAllowedHeaders(List.of("*"));
    config.setAllowCredentials(true);
    UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
    source.registerCorsConfiguration("/**", config);
    return source;
}
```

## 坑 4：敏感接口只做认证不做授权
`@PreAuthorize("isAuthenticated()")` 只检查“是否登录”，不检查“有没有权限”。生产环境所有敏感接口（删除、支付、管理）都必须做角色/权限检查。

## 坑 5：Token 不做过期或黑名单
- Access Token 一定要设置 exp，到期必须强制刷新。
- 用户改密码后，旧 Token 必须立即失效——用 Redis 存 Token 版本号，改密码时版本 +1。
- 被踢下线：把旧 Token 加进 Redis 黑名单。

## 坑 6：固定 Secret
JWT 的 HS256 Secret 不能硬编码在代码里或提交到 Git——用环境变量或配置中心（Nacos/Apollo）管理，并且**定期轮换**。

## 其他加固要点
- **HTTPS**：生产环境所有接口强制 HTTPS，否则 Token 会被中间人窃取。
- **限流防暴力破解**：登录接口每 IP 每分钟最多 5 次。
- **防重放**：JWT 加 jti（JWT ID），Redis 存已消费的 jti 一段时间，重复请求直接拒绝。
- **异常处理**：不要把 Spring Security 的默认 403 页面直接返回给用户，用自定义 AuthenticationEntryPoint 和 AccessDeniedHandler 返回标准 JSON。
- **登录日志**：记录每次登录的 IP、User-Agent、时间、结果，异常登录告警。

## 面试易错点
1. BCryptPasswordEncoder 单实例可以反复用，不需要每次 new。
2. CSRF 关掉不代表不需要考虑安全——JWT 场景下替代方案是 CORS + HTTPS。
3. Spring Security 默认异常返回 302 重定向到登录页，前后端分离项目必须自定义返回 JSON。', 'Spring Security CSRF 文档、阿里云安全最佳实践、OWASP 认证安全指南'),

(1534, 'Sa-Token vs Spring Security vs Shiro 对比与选型', '## 三个框架速览
| 维度 | Spring Security | Apache Shiro | Sa-Token |
|---|---|---|---|
| **成熟度** | 最高（Spring 官方、企业级标准） | 中（Apache 出品但停维） | 中（国人开源、活跃） |
| **复杂度** | 高（Filter 链、配置繁琐） | 中（简单易用） | 低（极简 API） |
| **功能** | 最全（认证/授权/OAuth2/JWT/SAML） | 够用（认证/授权/会话） | 够用（认证/授权/JWT/OAuth2） |
| **社区** | 最大 | 弱 | 中（国内活跃） |
| **学习曲线** | 陡峭 | 平缓 | 极平缓 |
| **无状态 JWT** | 支持（需配置） | 需扩展 | 原生支持 |
| **前后端分离** | 支持（需配置） | 支持 | 原生支持 |
| **微服务** | 原生支持 | 弱（需扩展） | 原生支持（RPC 会话同步） |

## 选 Shiro 的理由
- 老项目已用 Shiro，不想迁移。
- 小型单体应用、不需要 OAuth2 等高级功能。
- 团队对 Spring Security 不熟但对 Shiro 熟（Shiro API 确实好上手）。

**注意 Shiro 已停止演进**（Apache Incubator 状态，2024 年最后一次发版是 1.13.x 维护版本），新项目不推荐。

## 选 Sa-Token 的理由
- 前后端分离项目、无状态 JWT 是标配。
- 不想碰 Spring Security 的复杂 Filter 链配置。
- 微服务场景需要跨服务会话同步（Sa-Token Redis 方案很方便）。
- 学习成本最低——就 `StpUtil.login(id)`、`StpUtil.checkRole("ADMIN")`。

```java
// Sa-Token 使用示例
StpUtil.login(userId);                                // 登录
StpUtil.checkRole("ADMIN");                           // 检查角色
StpUtil.checkPermission("order:create");             // 检查权限
StpUtil.getLoginId();                                 // 获取当前登录用户
StpUtil.logout();                                     // 登出

// 注解也可以
@SaCheckRole("ADMIN")
@SaCheckPermission("order:create")
@GetMapping("/admin/order")
public List<Order> list() { ... }
```

## 选 Spring Security 的理由
- Spring Boot 生态首选、和 Spring 全家桶无缝集成。
- 需要 OAuth2 / OpenID Connect / SAML 等标准协议支持。
- 企业级需求：SAML 单点登录、LDAP 集成、Method Security。
- 团队已掌握 Spring 生态。

**大多数大厂新项目选 Spring Security**——规范复杂但成熟、安全、和 Spring Cloud 整合好。

## 我的选型建议
- 大厂新项目 / Spring Cloud 微服务 → **Spring Security**（标准、和全家桶无缝）。
- 中小型项目 / 前后端分离 / 不想折腾配置 → **Sa-Token**（简单够用）。
- 老项目已用 Shiro → 继续用 Shiro，别强行迁移（迁移成本 > 收益）。

## 面试易错点
1. Shiro 已停维不是谣言——Apache Shiro 2.0 已计划多年仍未发布，最后版本是 1.13.x 维护版。别在面试中推荐新项目用 Shiro。
2. Sa-Token 不是“山寨 Spring Security”——它有自己的设计思路，API 确实简洁，微服务跨服务鉴权是它的特色。
3. Spring Security 的 Filter 链复杂不代表它不好——复杂是因为**覆盖的场景太多**，简单场景也可以只配置几行。
4. 三个框架的 Token 都可以是 JWT 格式，但**生成和解析逻辑不同**——Sa-Token 有自己的 JWT 实现，不是 jjwt。', 'Spring Security 官方文档、Apache Shiro GitHub、Sa-Token 官网（sa-token.cc）');
