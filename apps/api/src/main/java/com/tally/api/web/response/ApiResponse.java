package com.tally.api.web.response;

import lombok.*;
import java.time.Instant;

@Data @Builder @NoArgsConstructor @AllArgsConstructor
public class ApiResponse<T> {
    private boolean success;
    private String code;      // e.g., "ORDER_CREATED"
    private int code_num;     // e.g., 32001
    private String message;
    private T data;
    private String timestamp;
    private String request_id;

    public static <T> ApiResponse<T> ok(String code, int num, String msg, T data, String reqId) {
        return ApiResponse.<T>builder()
                .success(true).code(code).code_num(num).message(msg)
                .data(data).timestamp(Instant.now().toString()).request_id(reqId).build();
    }
    public static <T> ApiResponse<T> fail(String code, int num, String msg, String reqId) {
        return ApiResponse.<T>builder()
                .success(false).code(code).code_num(num).message(msg)
                .data(null).timestamp(Instant.now().toString()).request_id(reqId).build();
    }
}
