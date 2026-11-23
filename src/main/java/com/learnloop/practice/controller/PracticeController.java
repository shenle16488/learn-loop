package com.learnloop.practice.controller;

import com.learnloop.common.api.PageResult;
import com.learnloop.common.api.Result;
import com.learnloop.common.exception.BusinessException;
import com.learnloop.practice.dto.SelfAnswerRequest;
import com.learnloop.practice.entity.SelfAnswer;
import com.learnloop.practice.repository.SelfAnswerRepository;
import com.learnloop.question.repository.QuestionRepository;
import com.learnloop.practice.dto.AnswerRecordDetail;
import com.learnloop.practice.dto.AnswerRecordView;
import com.learnloop.practice.dto.DailyGoalRequest;
import com.learnloop.practice.dto.DailyGoalView;
import com.learnloop.practice.dto.PracticeStats;
import com.learnloop.practice.dto.SubmitAnswerRequest;
import com.learnloop.practice.dto.SubmitAnswerResponse;
import com.learnloop.practice.dto.WeeklyReport;
import com.learnloop.practice.service.DailyGoalService;
import com.learnloop.practice.service.PracticeHistoryService;
import com.learnloop.practice.service.PracticeService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/practice")
@RequiredArgsConstructor
public class PracticeController {

    private final PracticeService practiceService;
    private final PracticeHistoryService historyService;
    private final DailyGoalService dailyGoalService;
    private final SelfAnswerRepository selfAnswerRepository;
    private final QuestionRepository questionRepository;

    /** 读取用户手动保存的答案（未 AI 批改，不参与任何统计） */
    @GetMapping("/questions/{id}/self-answer")
    public Result<SelfAnswer> selfAnswer(@PathVariable Long id,
                                         @RequestParam(defaultValue = "1") Long userId) {
        return Result.ok(selfAnswerRepository.findByUserIdAndQuestionId(userId, id).orElse(null));
    }

    /** 保存/覆盖用户自己的答案，不调用 AI、不写 answer_record */
    @PutMapping("/questions/{id}/self-answer")
    public Result<SelfAnswer> saveSelfAnswer(@PathVariable Long id,
                                             @RequestParam(defaultValue = "1") Long userId,
                                             @RequestBody SelfAnswerRequest req) {
        String content = req.content() == null ? "" : req.content().trim();
        if (content.isEmpty()) {
            throw new BusinessException(400, "答案内容不能为空");
        }
        if (!questionRepository.existsById(id)) {
            throw new BusinessException(404, "题目不存在: " + id);
        }
        SelfAnswer sa = selfAnswerRepository.findByUserIdAndQuestionId(userId, id)
                .orElseGet(SelfAnswer::new);
        sa.setUserId(userId);
        sa.setQuestionId(id);
        sa.setContent(content);
        return Result.ok(selfAnswerRepository.save(sa));
    }

    @org.springframework.web.bind.annotation.DeleteMapping("/questions/{id}/self-answer")
    public Result<java.util.Map<String, Object>> deleteSelfAnswer(
            @PathVariable Long id, @RequestParam(defaultValue = "1") Long userId) {
        selfAnswerRepository.findByUserIdAndQuestionId(userId, id)
                .ifPresent(selfAnswerRepository::delete);
        return Result.ok(java.util.Map.of("questionId", id));
    }

    @PostMapping("/answers")
    public Result<SubmitAnswerResponse> submit(@Valid @RequestBody SubmitAnswerRequest request,
                                               @RequestParam(defaultValue = "1") Long userId) {
        return Result.ok(practiceService.submit(userId, request));
    }

    /** 答题历史（分页） */
    @GetMapping("/records")
    public Result<PageResult<AnswerRecordView>> records(@RequestParam(defaultValue = "1") Long userId,
                                                        @RequestParam(defaultValue = "0") int page,
                                                        @RequestParam(defaultValue = "15") int size) {
        return Result.ok(historyService.records(userId, page, size));
    }

    /** 单次作答详情：我的答案 + AI 评语 + 参考答案 */
    @GetMapping("/records/{id}")
    public Result<AnswerRecordDetail> recordDetail(@PathVariable Long id,
                                                   @RequestParam(defaultValue = "1") Long userId) {
        return Result.ok(historyService.detail(userId, id));
    }

    /** 为历史作答记录补充/重新生成详细标准答案 */
    @PostMapping("/records/{id}/explain")
    public Result<String> explain(@PathVariable Long id,
                                  @RequestParam(defaultValue = "1") Long userId) {
        return Result.ok(practiceService.regenerateExplanation(userId, id));
    }

    /** 按题目获取详细解析：命中缓存直接返回，否则 AI 生成后缓存 */
    @GetMapping("/questions/{id}/explain")
    public Result<String> questionExplain(@PathVariable Long id) {
        return Result.ok(practiceService.explainQuestion(id));
    }

    /** 某题最近一次作答记录（含已保存的批改结果），用于避免重复调用 AI 批改 */
    @GetMapping("/questions/{id}/last-record")
    public Result<AnswerRecordDetail> lastRecord(@PathVariable Long id,
                                                 @RequestParam(defaultValue = "1") Long userId) {
        return Result.ok(historyService.lastRecordOfQuestion(userId, id));
    }

    /** 学习统计：累计答题、均分、正确率、连续天数、近 14 天趋势 */
    @GetMapping("/stats")
    public Result<PracticeStats> stats(@RequestParam(defaultValue = "1") Long userId) {
        return Result.ok(historyService.stats(userId));
    }

    /** 学习周报：近 7 天聚合、上周对比与薄弱知识点 */
    @GetMapping("/weekly-report")
    public Result<WeeklyReport> weeklyReport(@RequestParam(defaultValue = "1") Long userId) {
        return Result.ok(historyService.weeklyReport(userId));
    }

    /** 今日目标进度与连续打卡天数 */
    @GetMapping("/daily-goal")
    public Result<DailyGoalView> dailyGoal(@RequestParam(defaultValue = "1") Long userId) {
        return Result.ok(dailyGoalService.get(userId));
    }

    /** 设置每日目标题量 */
    @PutMapping("/daily-goal")
    public Result<DailyGoalView> updateDailyGoal(@RequestParam(defaultValue = "1") Long userId,
                                                 @Valid @RequestBody DailyGoalRequest request) {
        return Result.ok(dailyGoalService.update(userId, request.targetCount()));
    }
}
