# GDScript 语法速查

写给有 C 语言基础、但被 GDScript 的符号搞晕的人。只收你在这 6 周里真会用到的部分。

## 0. 先认这五个符号

| 符号 | 意思 | 例子 |
|---|---|---|
| `$` | 取子节点，等价于 `get_node()` | `$Sprite2D` 就是取名为 Sprite2D 的子节点 |
| `@` | 注解，给引擎看的标记 | `@export` 让变量出现在检查器里 |
| `:=` | 声明并让引擎**推断**类型 | `var speed := 400.0` |
| `->` | 函数返回值类型 | `func _ready() -> void:` |
| `%` | ①取余 ②字符串格式化 | `"得分 %d" % score` |

## 1. 变量

```gdscript
var hp = 10              # 动态类型，不推荐
var hp: int = 10         # 显式类型，推荐
var speed := 400.0       # 推断为 float，推荐
const MAX_HP := 100      # 常量
```

C 里你要写 `int hp = 10;`，在 GDScript 里类型写在**冒号后面**，而且可以不写。

常用类型：`int` `float` `bool` `String` `Vector2` `Array` `Dictionary` `Node`

## 2. 函数

```gdscript
func add(a: int, b: int) -> int:
    return a + b
```

缩进是语法的一部分，**没有大括号**，用 4 个空格（Tab 也行，但别混用）。函数体全部缩进。

## 3. 条件与循环

```gdscript
if hp <= 0:
    die()
elif hp < 20:
    print("危险")
else:
    pass                      # pass 表示"这里什么都不做"，不能留空

for i in range(5):            # 0 1 2 3 4
    print(i)

for mob in mobs:              # 遍历数组
    mob.queue_free()

while hp > 0:
    hp -= 1

match state:                  # 类似 switch，但不需要 break
    "idle":
        pass
    "run":
        pass
    _:                        # 默认分支
        pass
```

## 4. 数组和字典

```gdscript
var arr := [1, 2, 3]
arr.append(4)                 # 追加
arr.size()                    # 长度（不是 length）
arr.pop_back()                # 弹尾

var d := {"hp": 10, "name": "玩家"}
d["hp"] = 5
d.get("attack", 0)            # 取不到时给默认值，防崩溃
```

## 5. 类与继承（脚本的第一行）

```gdscript
extends CharacterBody2D       # 这个脚本"是"一个 CharacterBody2D
```

你新建脚本时选继承哪个节点，这一行自动生成。**它决定了你能用哪些内置属性和方法**，比如 `CharacterBody2D` 才有 `move_and_slide()`。

## 6. 节点的两个生命周期函数

```gdscript
func _ready() -> void:
    pass          # 节点进入场景树时调用一次，放初始化代码

func _process(delta: float) -> void:
    pass          # 每帧调用，delta 是这帧耗时（秒）

func _physics_process(delta: float) -> void:
    pass          # 固定频率调用（默认 60 次/秒），物理相关都写这里
```

**为什么都要乘 `delta`**：不同电脑帧率不同。`position.x += 400 * delta` 表示每秒移动 400 像素，跟帧率无关。不乘 `delta` 的游戏，在快电脑上动作会快一倍。

## 7. 取节点

```gdscript
$Player                       # 直接取子节点，最常用
$Player/AnimatedSprite2D      # 取孙节点
get_node("../Enemy")          # 往上找兄弟节点
```

`@onready` 的作用：`_ready()` 之前节点还没进场景树，直接取会报错。所以取引用要加这个：

```gdscript
@onready var sprite := $AnimatedSprite2D
```

## 8. 信号（signal）—— 最容易卡的地方

信号是"广播"，节点之间不互相调用，而是"我发出去了，谁关心谁接"。

```gdscript
signal hit(points: int)       # 1. 声明

hit.emit(10)                  # 2. 发射

hit.connect(_on_hit)          # 3. 连接（4.x 写法，不要用旧教程里的 connect("hit", ...)）

func _on_hit(points: int) -> void:
    score += points
```

内置信号同理：`$Button.pressed.connect(_on_pressed)`。

## 9. 实例化场景

```gdscript
@export var mob_scene: PackedScene    # 在检查器里把场景文件拖进来

func spawn():
    var mob = mob_scene.instantiate()  # 造一个
    mob.position = Vector2(100, 0)
    add_child(mob)                     # 挂到当前节点下，它才"活"过来
```

## 10. 输入

```gdscript
# 单键判断（写在 _process 里）
if Input.is_action_pressed("ui_accept"):
    pass

# 方向输入，返回一个长度不超过 1 的向量
var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
```

`"ui_left"` 这些是**动作名**，不是按键名。在 项目设置 → 输入映射 里定义，这也是你后面加"空格=慢动作"的地方。

## 11. 计时与等待

```gdscript
await get_tree().create_timer(2.0).timeout   # 等 2 秒再继续
```

`await` 只能写在函数里，且会让这个函数"暂停"，不影响其他节点。

## 12. 打印与调试

```gdscript
print("hp = ", hp)
print("hp = %d, name = %s" % [hp, name])
push_error("出错了")          # 在调试器里标红
```

## 对照表：C 的直觉 → GDScript 的写法

| 你想写 | C | GDScript |
|---|---|---|
| 分号 | 每行必有 | **没有** |
| 代码块 | `{ }` | 缩进 |
| 类型声明 | `int hp = 0;` | `var hp: int = 0` |
| 数组长度 | `sizeof(a)/sizeof(a[0])` | `a.size()` |
| 结构体 | `struct` | `Dictionary` 或 `class_name` 自定义类 |
| 函数指针 | `void (*f)(int)` | 信号 `signal` |
| 空指针崩溃 | 段错误 | 报 "null instance" 红字 |

## 遇到报错怎么读

GDScript 的报错会给出**文件名 + 行号 + 一句英文**。规则：

1. 先看行号，去看那一行
2. 再看最后一行英文，那是真正的错误类型
3. 常见三种：
   - `Invalid call. Nonexistent function 'xxx' in base 'null instance'` → 节点没取到，检查 `$` 里的名字拼写、或者没加 `@onready`
   - `Invalid get index 'xxx' (on base: 'Nil')` → 对象是空的
   - `Parse Error: Expected ...` → 缩进或符号写错了

## 学习顺序

1. 官方「渐进式教程」6 节（约 3 小时），这是语法地基
2. GDQuest 的 Learn GDScript From Zero（浏览器里做练习，约 10 小时，挑着做）
3. 再回去做「你的第一个 2D 游戏」

顺序反了，就会一直在"这句代码为什么这么写"里打转。
