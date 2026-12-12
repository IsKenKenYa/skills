// 帧循环：真实帧和预测帧交替渲染，真实帧渲染后缓存颜色、深度、相机矩阵信息用于预测帧生成
void FrameLoop(FG_Context_GLES* context) {
    uint32_t frameNum = 0;
    
    // 帧生成属性配置结构体
    FG_DispatchDescription_GLES dispatchData {
        .inputColor = 0U,
        .inputDepthStencil = 0U,
        .viewProj{},
        .invViewProj{},
        .outputColor = 0U
    };
    
    uint32_t inputColor = 0;
    uint32_t inputDepthStencil = 0;
    uint32_t outputColor = 0;
    FG_Mat4x4 preViewProj;
    FG_Mat4x4 preInvViewProj;
    
    bool isGameRunning = true;
    
    while (isGameRunning) {
        frameNum++;
        
        if ((frameNum & 1) != 0) {
            // 真实帧渲染阶段：渲染当前帧并缓存颜色、深度、相机矩阵等信息，用于下一帧预测帧生成
            inputColor = RenderRealFrame();
            inputDepthStencil = GetDepthStencilBuffer();
            GetCameraMatrix(&preViewProj, &preInvViewProj);
            
            RenderUI();
            PresentFrame(inputColor);
        } else {
            // 预测帧渲染阶段：传入上一帧真实渲染帧信息，调用HMS_FG_Dispatch_GLES生成预测帧
            dispatchData.inputColor = inputColor;
            dispatchData.inputDepthStencil = inputDepthStencil;
            dispatchData.outputColor = outputColor;
            dispatchData.viewProj = preViewProj;
            dispatchData.invViewProj = preInvViewProj;
            
            // 生成预测帧，更新预测帧缓冲区的内存
            FG_ErrorCode errorCode = HMS_FG_Dispatch_GLES(context, &dispatchData);
            
            if (errorCode == FG_SUCCESS) {
                // 预测帧生成成功，绘制UI并送显
                RenderUI();
                PresentFrame(outputColor);
            } else if (errorCode == FG_COLLECTING_PREVIOUS_FRAMES) {
                // 传入真实帧数量未达阈值，无预测帧生成，不送显预测帧，继续渲染下一帧真实帧
                std::cout << "Collecting previous frames, skip predicted frame presentation" << std::endl;
            } else {
                // 预测帧生成失败，跳过预测帧送显，等待下一帧真实帧
                std::cerr << "Failed to generate predicted frame, error: " << errorCode << std::endl;
            }
        }
        
        if (ShouldExitGame()) {
            isGameRunning = false;
        }
    }
}

uint32_t RenderRealFrame() {
    GLuint colorBuffer;
    glGenTextures(1, &colorBuffer);
    glBindTexture(GL_TEXTURE_2D, colorBuffer);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, 1280, 720, 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
    
    glClearColor(0.2f, 0.3f, 0.4f, 1.0f);
    glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT | GL_STENCIL_BUFFER_BIT);
    
    // 静态物体所占区域的模板值标记为0xxx xxxx
    glStencilFunc(GL_ALWAYS, 0x00, 0xFF);
    glStencilOp(GL_KEEP, GL_KEEP, GL_KEEP);
    RenderStaticObjects();
    
    // 动态物体所占区域的模板值标记为1xxx xxxx
    glStencilFunc(GL_ALWAYS, 0x80, 0xFF);
    glStencilOp(GL_KEEP, GL_KEEP, GL_KEEP);
    RenderDynamicObjects();
    
    return colorBuffer;
}

void RenderStaticObjects() {
    glBegin(GL_TRIANGLES);
    glColor3f(0.5f, 0.5f, 0.5f);
    glVertex3f(-0.5f, -0.5f, 0.0f);
    glVertex3f(0.5f, -0.5f, 0.0f);
    glVertex3f(0.0f, 0.5f, 0.0f);
    glEnd();
}

void RenderDynamicObjects() {
    glBegin(GL_QUADS);
    glColor3f(0.8f, 0.2f, 0.2f);
    glVertex3f(-0.3f, -0.3f, -0.5f);
    glVertex3f(0.3f, -0.3f, -0.5f);
    glVertex3f(0.3f, 0.3f, -0.5f);
    glVertex3f(-0.3f, 0.3f, -0.5f);
    glEnd();
}

void RenderUI() {
    glMatrixMode(GL_PROJECTION);
    glLoadIdentity();
    glOrtho(-1.0, 1.0, -1.0, 1.0, -1.0, 1.0);
    
    glBegin(GL_LINES);
    glColor3f(1.0f, 1.0f, 1.0f);
    glVertex2f(-0.9f, 0.9f);
    glVertex2f(0.9f, 0.9f);
    glEnd();
}

void GetCameraMatrix(FG_Mat4x4* viewProj, FG_Mat4x4* invViewProj) {
    for (int i = 0; i < 16; i++) {
        viewProj->matrix[i] = (i % 5 == 0) ? 1.0f : 0.0f;
        invViewProj->matrix[i] = (i % 5 == 0) ? 1.0f : 0.0f;
    }
}

void PresentFrame(uint32_t buffer) {
    glBindTexture(GL_TEXTURE_2D, buffer);
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
}

bool ShouldExitGame() {
    static int frameCount = 0;
    frameCount++;
    return frameCount >= 100;
}