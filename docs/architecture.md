# Architecture

## CHIP-8 背景簡介

CHIP-8 是一種簡單的虛擬機器，最初設計用於在 1970 年代的計算機上執行遊戲。它的指令長度固定為 2 bytes，整體架構比真實 CPU 單純很多，因此常被拿來當作模擬器入門題目。

這個專案使用 C 與 SDL2 實作 CHIP-8，重點在於：

- 從記憶體讀取 opcode
- 解碼並執行指令
- 更新畫面緩衝
- 處理鍵盤輸入
- 維護 delay timer 與 sound timer

## 記憶體配置

- `0x000 ~ 0x1FF`：保留給字型資料與系統區域使用
- `0x200` 起：ROM 載入起始位置，也是程式計數器 `pc` 開始執行的位置
- 總記憶體大小為 `4096 bytes`

在這個專案中，初始化時會先把預設字型資料載入到前段記憶體，之後再把 ROM 載入到 `0x200` 之後的位置，避免覆蓋掉字型與保留區。

## 模組分工

### `chip8.c`

核心模擬器邏輯，負責：

- 初始化模擬器狀態
- 載入 ROM 到記憶體
- 執行每個 CPU cycle
- 維護暫存器、記憶體、stack、timer 與畫面緩衝

#### `void chip8_init`

- 初始化函式
- 設定亂數，避免每次啟動遊戲時隨機結果完全相同
- 將 `pc` 設為 `0x200`
- 將 `I` 與 `sp` 設為 0
- 清空記憶體、暫存器、堆疊、畫面與鍵盤狀態
- 載入預設字型到記憶體前段

#### `int chip8_load_rom`

- 用二進位模式打開 ROM 檔案
- 將 ROM 載入到記憶體的 `0x200` 開始位置
- 檢查檔案大小是否超過可用記憶體
- 若超過 `MEMORY_SIZE - 0x200`，則回報錯誤並停止載入

#### `void chip8_emulate_cycle`

這是 CHIP-8 每一個 CPU 週期的核心執行函式。

主要工作是：

- 從 `pc` 對應的記憶體位置取出 2 bytes
- 組合成 16-bit opcode
- 根據 opcode 類型解碼
- 執行對應的 CHIP-8 指令
- 最後更新 delay timer 與 sound timer

### `display.c`

顯示系統，負責：

- 初始化 SDL 視窗與 renderer
- 將 CHIP-8 的 `gfx` 像素資料繪製到畫面上
- 程式結束時釋放視窗與 renderer

#### `int display_init`

- 初始化 SDL 的顯示系統
- 建立視窗與渲染器
- 如果視窗或渲染器建立失敗，輸出錯誤訊息並清理資源
- 使用 `SDL_RENDERER_ACCELERATED` 啟用硬體加速
- 使用 `SDL_RENDERER_PRESENTVSYNC` 啟用垂直同步，避免畫面撕裂
- 初始時將畫面清成黑色

#### `void display_render`

- 先將畫面清為黑色
- 再以白色繪製 CHIP-8 開啟的像素
- 依據 `gfx` 陣列內容逐點畫出放大後的像素方塊
- 最後把 renderer 內容顯示到視窗上

#### `void display_destroy`

- 檢查 renderer 與 window 是否存在
- 釋放 SDL renderer 與 window
- 呼叫 `SDL_Quit()` 做最後清理

### `input.c`

輸入邏輯，負責：

- 接收 SDL 鍵盤事件
- 判斷目前是 keydown 還是 keyup
- 將實體鍵盤映射到 CHIP-8 的 16 鍵鍵盤陣列

#### `void input_update`

- 根據事件型態決定按鍵值是 1 還是 0
- 透過 `e->key.keysym.sym` 取得按下或放開的鍵
- 把實體按鍵對應到 `chip8->keypad[0x0 ~ 0xF]`

CHIP-8 的常見鍵盤對應如下：

```text
1 2 3 4
Q W E R
A S D F
Z X C V
```

對應到 CHIP-8 keypad：

```text
1 2 3 C
4 5 6 D
7 8 9 E
A 0 B F
```

### `main.c`

程式入口，負責：

- 檢查命令列參數
- 初始化 `Chip8` 與 `Display`
- 載入 ROM
- 進入主迴圈
- 持續處理輸入、執行 CPU cycle、刷新畫面
- 結束前釋放資源

#### `main.c` 的主要流程

- 檢查使用者是否有提供 ROM 檔案路徑
- 呼叫 `chip8_init(&chip8)` 初始化模擬器狀態
- 呼叫 `chip8_load_rom(&chip8, argv[1])` 載入 ROM
- 呼叫 `display_init(&disp)` 建立 SDL 視窗與渲染器
- 進入主迴圈後持續處理：
  - `SDL_PollEvent`
  - `input_update`
  - `chip8_emulate_cycle`
  - `display_render`
  - `SDL_Delay(1000 / 60)`
- 離開主迴圈後執行 `display_destroy(&disp)`

## `chip8_emulate_cycle` 解碼流程

`chip8_emulate_cycle` 是模擬器最核心的函式，流程如下：

1. 從記憶體 `pc` 位置讀取連續 2 bytes
2. 將這 2 bytes 組合成 1 條 16-bit opcode
3. 使用位元遮罩 `opcode & 0xF000` 取出高 4 bits，判斷這條指令屬於哪一大類
4. 再依指令格式拆出需要的參數，例如：
   - `X`
   - `Y`
   - `NN`
   - `NNN`
5. 執行對應動作，例如：
   - 清畫面
   - 跳躍
   - 比較
   - 加法
   - 畫圖
   - 讀鍵盤
   - 更新計時器

這個專案的取指方式是：

```c
uint16_t opcode = (chip8->memory[chip8->pc] << 8) | chip8->memory[chip8->pc + 1];
```

意思是把高位 byte 左移 8 bits，與低位 byte 組合成一條完整指令。

## Opcode 分類

```text
0x0000 -> 系統指令 (CLS, RET)
0x1000 -> 跳躍 JP addr
0x2000 -> 呼叫子程式 CALL addr
0x3000 -> 相等判斷 SE Vx, byte
0x4000 -> 不相等判斷 SNE Vx, byte
0x5000 -> 相等判斷 SE Vx, Vy
0x6000 -> 設定暫存器 LD Vx, byte
0x7000 -> 加法 ADD Vx, byte
0x8000 -> 算術與邏輯運算類（AND, OR, XOR, ADD 等）
0x9000 -> 不相等判斷 SNE Vx, Vy
0xA000 -> 設定 I 寄存器 LD I, addr
0xB000 -> 相對跳躍 JP V0, addr
0xC000 -> 亂數產生 RND Vx, byte
0xD000 -> 畫圖 DRW Vx, Vy, nibble
0xE000 -> 鍵盤判斷 EX9E / EXA1
0xF000 -> 計時器、記憶體相關操作
```

## 補充說明

### 字型資料

這個專案內建 CHIP-8 預設字型，內容包含 `0` 到 `F` 共 16 個字元，每個字元佔 `5 bytes`。初始化時會先寫入記憶體前段，後續 `LD F, Vx` 指令會依照字元索引計算對應字型位置。

### 定時器

在每次 `chip8_emulate_cycle` 結尾：

- 若 `delay_timer > 0`，則遞減
- 若 `sound_timer > 0`，則遞減
- 當 `sound_timer == 1` 時，程式目前保留了發出 beep 的註解位置，但尚未真正實作音效

## 參考資料

- [opcode 參考 1](http://devernay.free.fr/hacks/chip8/C8TECH10.HTM)
- [opcode 參考 2](https://en.wikipedia.org/wiki/CHIP-8#Opcode_table)
- [SDL2 文件](https://wiki.libsdl.org/SDL2/FrontPage)
