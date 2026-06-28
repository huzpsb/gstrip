# gstrip

一个用于 Go 二进制文件的符号信息混淆/剥离工具。

写 Go 的同学都知道，`-ldflags "-s -w" -trimpath` 基本只能糊弄鬼。二进制往 IDA 里一拖，包名、函数名、源码路径仍然看得清清楚楚。

<img width="1280" height="586" alt="Screenshot 2026-06-29 071028" src="https://github.com/user-attachments/assets/7c8cb22f-b75a-4c5c-a0b1-15b90ef77862" />


`gstrip` 的目标是把 Go 二进制中用于逆向分析的符号、路径、栈信息等内容替换成更难直接识别的内容，让库函数和业务函数混在一起，增加静态分析成本。

这不是 `garble` 那种代码混淆器，更像 Go 二进制上的 ProGuard。毕竟目前还没有 Go 的 Lumina Server，不是吗（笑）

## 特性

- 混淆 Go Build ID、源码文件池、栈回溯符号、Build Info / Path Info 等信息。
- 支持生成 mapping 文件，用于后续还原被混淆后的堆栈。
- 不改源码，不参与编译流程，直接处理已经构建好的 Go 二进制。
- 支持到 Go 1.25。
- 原则上覆盖常见文件类型与架构，包括 Windows、Linux、WASM 以及 ppc64、s390x 等相对冷门架构。

## 安装与构建

```powershell
go build -trimpath -ldflags "-s -w" -o gstrip.exe .
```

处理目标程序时，也建议目标程序使用类似参数构建：

```powershell
go build -trimpath -ldflags "-s -w" -o app.exe .
```

## 使用

### Strip Mode

处理一个 Go 二进制文件：

```powershell
gstrip [-o output_file] [-m mapping_file] input_file
```

示例：

```powershell
gstrip -m app.map .\app.exe
```

如果没有指定 `-o`，默认输出到同目录下的 `*_out` 文件，例如 `app_out.exe`。

参数说明：

| 参数 | 说明 |
|------|------|
| `-o` | 指定输出文件路径 |
| `-m` | 指定 mapping 文件路径，用于后续还原堆栈 |

### Retrace Mode

`gstrip` 可以用 mapping 文件还原被混淆后的堆栈。

```powershell
gstrip -r [-s stacktrace_file] [-o output_file] mapping_file
```

用法示例：

```powershell
gstrip -r .\app.map
```

或者从文件读取堆栈并输出到文件：

```powershell
gstrip -r -s .\panic.txt -o .\panic.original.txt .\app.map
```

参数说明：

| 参数 | 说明 |
|------|------|
| `-r` | 启用 retrace/remap 模式 |
| `-s` | 指定待还原的堆栈文件；不指定时从标准输入交互读取 |
| `-o` | 指定还原结果输出文件；不指定时输出到标准输出 |

## Retrace 示例

先处理二进制并生成 mapping：

```log
PS C:\tmp> gstrip -m sample.map .\go_build_hello_woorld.exe
2026/06/29 07:20:09 INFO                   __         .__
2026/06/29 07:20:09 INFO     ____  _______/  |________|__|_____
2026/06/29 07:20:09 INFO    / ___\/  ___/\   __\_  __ \  \____ \
2026/06/29 07:20:09 INFO   / /_/  >___ \  |  |  |  | \/  |  |_> >
2026/06/29 07:20:09 INFO   \___  /______> |__|  |__|  |__|   __/
2026/06/29 07:20:09 INFO  /_____/                        |__|
2026/06/29 07:20:09 INFO         GoStrip | Author: @hs_qwq
2026/06/29 07:20:09 INFO ==========================================================
2026/06/29 07:20:09 INFO > REMEMBER TO -ldflags '-s -w' -trimpath WHEN BUILDING! <
2026/06/29 07:20:09 INFO 
2026/06/29 07:20:09 INFO Starting Step 1: Go Build ID
2026/06/29 07:20:09 INFO step1 success extracted=1 start=1552 end=1635
2026/06/29 07:20:09 INFO End Step 1
2026/06/29 07:20:09 INFO 
2026/06/29 07:20:09 INFO Starting Step 2: Source File Pool
2026/06/29 07:20:09 INFO Success count=216 blockStart=1066784 blockEnd=1071587 first=internal/abi/escape.go last=hello_woorld/main.go
2026/06/29 07:20:09 INFO End Step 2
2026/06/29 07:20:09 INFO 
2026/06/29 07:20:09 INFO Starting Step 3: Stack Trace
2026/06/29 07:20:09 INFO Success count=2744 blockStart=986848 blockEnd=1064123 first=go:buildid last=go:textfipsend
2026/06/29 07:20:09 INFO End Step 3
2026/06/29 07:20:09 INFO 
2026/06/29 07:20:09 INFO Starting Step 4: Path Info
2026/06/29 07:20:09 INFO Build info block found, generating fake start=979120 end=981343 size=2223
2026/06/29 07:20:09 INFO step4 success: replaced build info block with fake count=2 start=979120 end=981343 size=2223
2026/06/29 07:20:09 INFO End Step 4
2026/06/29 07:20:09 INFO 
2026/06/29 07:20:09 INFO Strip completed successfully output=go_build_hello_woorld_out.exe
2026/06/29 07:20:09 INFO Mapping file written mapping=sample.map
```

原始程序的 panic 堆栈：

```log
PS C:\tmp> .\go_build_hello_woorld.exe
Hello, World!
panic: 1

goroutine 1 [running]:
main.(*test).Say(0xc0000021c0?)
        hello_woorld/main.go:17 +0x59
main.main()
        hello_woorld/main.go:9 +0x18
```

处理后的程序堆栈：

```log
PS C:\tmp> .\go_build_hello_woorld_out.exe
Hello, World!
panic: 1

goroutine 1 [running]:
tls.SendJDxyUUg({0x7ff60236a780?, 0x7ff6023ad470?})
        log/encodeesd.go:802 +0x168
xml.Struct.Sendk(0xc0000021c0?)
        sort/repo/index8s.go:17 +0x59
io.Growav()
        sort/repo/index8s.go:9 +0x18
sql.GetlEBLD()
        compare9fbxk.go:285 +0x27d
context.DelWvx({})
        graphics/marshal.go:1693 +0x1
```

使用 mapping 还原后：

```log
PS C:\tmp> gstrip -r .\sample.map
PS C:\tmp> .\go_build_hello_woorld_out.exe
Hello, World!
panic: 1

goroutine 1 [running]:
runtime.gopanic({0x7ff60236a780?, 0x7ff6023ad470?})
        runtime/panic.go:802 +0x168
main.(*test).Say(0xc0000021c0?)
        hello_woorld/main.go:17 +0x59
main.main()
        hello_woorld/main.go:9 +0x18
runtime.main()
        runtime/proc.go:285 +0x27d
runtime.goexit({})
        runtime/asm_amd64.s:1693 +0x1
```

也就是说，堆栈对用户不透明，但你可以正常还原。是不是非常方便。

## 与 garble 的区别

`garble` 是编译期代码混淆器，效果更深入，但在一些场景里对杀毒软件并不友好。

`gstrip` 不是编译期混淆器，它更偏向对 Go 二进制中残留的符号、路径、栈回溯信息做后处理。对于正常开源软件，`gstrip` 在某些情况下甚至可以改善杀软误报。

以 [OneAPI](https://github.com/songquanpeng/one-api/releases/download/v0.6.10/one-api.exe) 为例，原始二进制在 VirusTotal 上有 3/71 的误判：

<img width="583" height="469" alt="Screenshot 2026-06-29 071437" src="https://github.com/user-attachments/assets/017d7a84-a465-42e4-a9d9-de1df0fa819f" />

而 `gstrip` 处理后可以消除这些误判：

<img width="709" height="618" alt="Screenshot 2026-06-29 071504" src="https://github.com/user-attachments/assets/da128c93-996e-41f9-86d0-c584b859c31d" />


注意：OneAPI 是正常的开源软件，作者是 songquanpeng 先生，我没有参与 OneAPI 开发。这里仅用于说明 `gstrip` 对误报的影响。

## 反射与 Build Info 兼容性

别想了，稀烂（

如果你的程序强依赖反射中的函数名、文件路径、Build Info 或类似运行时元信息，使用前请自己充分测试。

## 为什么不用 boy-hack/go-strip

<img width="944" height="584" alt="Screenshot 2026-06-29 072556" src="https://github.com/user-attachments/assets/1fb9ff63-32f4-4268-90dd-a91c7e7fd38f" />


~~为什么你不往 IDA 里面拖一下试一试呢 这他喵的符号全在啊~~

## YARA

如果你希望检测经过 `gstrip` 处理的文件，可以使用下列 YARA 规则：

```yara
rule detect_gstrip {
    strings:
        $str = "hsqwq_wm"
    condition:
        $str
}
```

## 兼容性

已覆盖测试的目标包括：

| GOOS | GOARCH |
|------|--------|
| `linux` | `386`, `amd64`, `arm`, `arm64`, `loong64`, `mips`, `mips64`, `ppc64`, `ppc64le`, `s390x`, `riscv64` |
| `windows` | `386`, `amd64`, `arm64` |
| `js` | `wasm` |

原则上 wasm、ppc64、s390x 之类的阴间架构也测了，但毕竟可能有疏漏。如果遇到问题，请开 issue 或联系作者。

## 下载

请从 GitHub Releases 下载构建好的附件。

## 源码

可能会公开吧，但是现在太乱了，让我理理再说。

## Disclaimer

`gstrip`（以下简称“本工具”）是一个中性的技术工具，设计初衷在于帮助开发者保护其知识产权，例如通过对 Go 二进制文件中的符号信息进行混淆，增加逆向工程的难度，从而防止未经授权的代码分析、盗用或篡改。

本工具本身不包含恶意代码，也不以破坏、入侵或非法获取他人信息为目的。使用本工具时，使用者必须严格遵守所在国家或地区的法律法规。任何将本工具用于非法或不当目的（包括但不限于制作或分发恶意软件、绕过安全检测、侵害他人合法权益等）的行为，均与本工具的作者及贡献者无关。若因滥用本工具而导致任何法律纠纷或损失，滥用者须自行承担全部后果。

此外，本工具按“现状”提供，不作任何形式的明示或默示保证，包括但不限于对适销性、特定用途适用性、不侵权以及持续无错误运行的保证。使用者应自行评估并承担使用本工具所带来的全部风险。在任何情况下，作者及贡献者均不对因使用或无法使用本工具而导致的任何直接、间接、偶然、特殊或后果性损害（包括但不限于数据丢失、业务中断、安全性问题等）承担责任。

如您不同意上述条款，请勿使用本工具。一旦使用，即视为您已充分理解并同意本免责声明的所有内容。


