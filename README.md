# CHIP-8 Emulator

這是一個使用 C 與 SDL2 實作的 CHIP-8 模擬器。

## 專案介紹

- 使用 C 語言實作 CHIP-8 核心邏輯
- 使用 SDL2 處理視窗顯示與鍵盤輸入
- 內附多個 ROM，可用來做手動測試與整體驗證

## 編譯方式

```bash
make
```

編譯完成後，執行檔會輸出到 `build/chip8`。

## 執行方式

```bash
./build/chip8 roms/pong.ch8
```

也可以指定其他 ROM：

```bash
./build/chip8 roms/Tank.ch8
./build/chip8 roms/test_opcode.ch8
./build/chip8 roms/Keypad_Test.ch8
```

## 測試流程

這個專案目前沒有自動化測試，主要透過測試 ROM 做手動驗證。

建議流程：

```bash
make clean
make
./build/chip8 roms/test_opcode.ch8
./build/chip8 roms/Keypad_Test.ch8
./build/chip8 roms/pong.ch8
./build/chip8 roms/Tank.ch8
```

## ROM 說明

- `roms/test_opcode.ch8`：檢查 opcode 執行是否正確
- `roms/Keypad_Test.ch8`：檢查鍵盤對應是否正確
- `roms/pong.ch8`：檢查整體遊戲流程、畫面刷新與輸入
- `roms/Tank.ch8`：檢查另一個實際遊戲場景是否能正常運作

更多實作與架構說明請看 `docs/architecture.md`。
