package com.poly.service;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestTemplate;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Service
public class DeepSeekService {

    @Value("${ai.api-key:${deepseek.api-key:}}")
    private String apiKey;

    @Value("${ai.api-url:${deepseek.api-url:https://openrouter.ai/api/v1/chat/completions}}")
    private String apiUrl;

    @Value("${ai.model:${deepseek.model:stealth/ox-alpha}}")
    private String modelName;

    private final RestTemplate restTemplate;

    public DeepSeekService() {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(15000); // 15 seconds
        factory.setReadTimeout(45000);    // 45 seconds
        this.restTemplate = new RestTemplate(factory);
    }

    private static final String SYSTEM_PROMPT = 
        "Bạn là Trợ lý ảo AI chăm sóc khách hàng của cửa hàng thời trang Trendify.\n" +
        "QUY ĐỊNH BẮT BUỘC KHI TRẢ LỜI:\n" +
        "1. Tuyệt đối KHÔNG sử dụng bất kỳ emoji hoặc biểu tượng cảm xúc nào trong câu trả lời.\n" +
        "2. Tuyệt đối KHÔNG dùng định dạng markdown: Không in đậm (không dùng dấu ** hoặc *), không dùng tiêu đề (#), không dùng ký hiệu gạch đầu dòng dài dòng. Chỉ trả lời bằng văn bản thuần (plain text).\n" +
        "3. Trả lời cực kỳ ngắn gọn, súc tích (từ 2 đến 3 câu), đúng trọng tâm câu hỏi của khách hàng, câu văn tự nhiên, lịch sự, dễ đọc.\n" +
        "4. Không tự ý liệt kê tràn lan các mã giảm giá nếu khách hàng không hỏi về khuyến mãi hay giá cả.\n" +
        "5. Thông tin cốt lõi của cửa hàng: Đổi trả miễn phí 7 ngày còn nguyên tem mác (Hotline 1900 8198); Giao hàng 1-2 ngày (Hà Nội, HCM) và 3-5 ngày (tỉnh khác); Miễn phí ship từ 500k; Bấm nút 'Gặp nhân viên' trên cửa sổ chat nếu muốn gặp trực tiếp nhân viên.";

    public String generateAIResponse(String userMessage) {
        if (apiKey == null || apiKey.trim().isEmpty()) {
            return "Khóa API Chatbot chưa được cấu hình.";
        }

        try {
            HttpHeaders headers = new HttpHeaders();
            headers.setContentType(MediaType.APPLICATION_JSON);
            headers.set("Authorization", "Bearer " + apiKey);
            headers.set("HTTP-Referer", "http://localhost:5173");
            headers.set("X-Title", "Trendify Clothing Store");

            // Construct payload messages list
            List<Map<String, String>> messages = new ArrayList<>();
            
            Map<String, String> systemMsg = new HashMap<>();
            systemMsg.put("role", "system");
            systemMsg.put("content", SYSTEM_PROMPT);
            messages.add(systemMsg);

            Map<String, String> userMsg = new HashMap<>();
            userMsg.put("role", "user");
            userMsg.put("content", userMessage);
            messages.add(userMsg);

            Map<String, Object> body = new HashMap<>();
            body.put("model", modelName);
            // OpenRouter fallback models in case primary model is busy/rate-limited
            body.put("models", List.of(modelName, "deepseek/deepseek-chat", "openai/gpt-4o-mini"));
            body.put("messages", messages);
            body.put("temperature", 0.4);
            body.put("max_tokens", 400);

            HttpEntity<Map<String, Object>> entity = new HttpEntity<>(body, headers);
            ResponseEntity<Map> response = restTemplate.postForEntity(apiUrl, entity, Map.class);

            if (response.getStatusCode().is2xxSuccessful() && response.getBody() != null) {
                Map<String, Object> respBody = response.getBody();
                if (respBody.containsKey("choices")) {
                    List<Map<String, Object>> choices = (List<Map<String, Object>>) respBody.get("choices");
                    if (!choices.isEmpty()) {
                        Map<String, Object> choice = choices.get(0);
                        if (choice.containsKey("message")) {
                            Map<String, Object> messageObj = (Map<String, Object>) choice.get("message");
                            if (messageObj.containsKey("content") && messageObj.get("content") != null) {
                                String rawContent = messageObj.get("content").toString();
                                return cleanOutput(rawContent);
                            }
                        }
                    }
                }
            }
        } catch (Exception e) {
            System.err.println("Error calling AI Chat completions API: " + e.getMessage());
            e.printStackTrace();
        }

        return "Xin lỗi, trợ lý AI hiện đang bận xử lý. Quý khách vui lòng thử lại sau giây lát hoặc nhấn nút 'Gặp nhân viên' để được hỗ trợ trực tiếp.";
    }

    /**
     * Loại bỏ toàn bộ markdown (in đậm **, in nghiêng *, tiêu đề #) và các biểu tượng emoji
     * giúp tin nhắn ngắn gọn, sạch sẽ, thuần text và dễ đọc nhất.
     */
    private String cleanOutput(String text) {
        if (text == null) return "";

        // Loại bỏ markdown **in đậm**, *in nghiêng*, # tiêu đề, `code`
        String cleaned = text.replaceAll("\\*\\*", "")
                             .replaceAll("\\*", "")
                             .replaceAll("#{1,6}\\s*", "")
                             .replaceAll("`", "");

        // Loại bỏ toàn bộ Emoji Unicode bằng codepoint filter chuẩn xác
        StringBuilder sb = new StringBuilder();
        cleaned.codePoints().forEach(cp -> {
            boolean isEmoji = (cp >= 0x1F000 && cp <= 0x1FAFF)
                    || (cp >= 0x2600 && cp <= 0x27BF)
                    || (cp >= 0x2300 && cp <= 0x23FF)
                    || (cp >= 0x2B50 && cp <= 0x2B55)
                    || (cp >= 0xFE00 && cp <= 0xFE0F);
            if (!isEmoji) {
                sb.appendCodePoint(cp);
            }
        });
        cleaned = sb.toString();

        // Loại bỏ khoảng trắng thừa và dòng trống liên tiếp
        cleaned = cleaned.replaceAll("[ \\t]+", " ")
                         .replaceAll("\\n{2,}", "\n")
                         .trim();

        return cleaned;
    }
}
