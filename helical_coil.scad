// ============================================================
//  螺旋手环 — Spiral Flat-Strip Bracelet
//  仿动画风格精确还原：
//    · 2 整圈（两端同角度方向，一上一下）
//    · 单边收拢的梯形端头：上沿固定，下沿向上沿靠拢
//      → 端面为斜切，形成梯形/平行四边形刀刃状
//    · 外侧双棱倒角产生金属高光
//    · 圈间距 ≈ 条带宽度（约 1.05 倍）
// ============================================================

// ===== 参数 =====
inner_radius    = 30;    // mm  内径（轴心→条带内侧），60mm内径≈188mm腕围
strip_t         = 1.5;   // mm  条带厚度（径向，全程不变）
strip_w         = 6;   // mm  条带宽度（轴向）
turns           = 2.1;     // 整圈数
gap             = 5.5;   // mm  圈间净距（≈ strip_w；图中目测约 1.05×）
chamfer         = 0.35;  // mm  外侧棱边倒角量
taper_deg       = 13;    // °   每端渐尖弧度范围
taper_end_ratio = 0.25;  // 端头保留宽度比例（梯形短底边 ≈ strip_w × 0.25）
seg             = 120;   // 每圈分段数

$fn = 48;

// ===== 内部计算 =====
pitch = strip_w + gap;
mid_r = inner_radius + strip_t / 2;
N     = round(seg * turns);
ts    = max(1, round(taper_deg / 360 * seg));

// ============================================================
// ===== 宽度缩放函数 =====
// 端头区间内从 taper_end_ratio 线性升到 1.0
// ============================================================
function sw(k) =
    (k < ts)     ? taper_end_ratio + (1 - taper_end_ratio) * (k / ts)
  : (k > N-2-ts) ? taper_end_ratio + (1 - taper_end_ratio) * ((N-2-k) / ts)
  : 1.0;

// ============================================================
// ===== 截面多边形：单边偏移，支持两端镜像 =====
//
//   flp=false（起始端）：上沿固定在 +strip_w/2，下沿向上靠拢
//                         → 尖头指向 +Z（螺旋前进）方向
//   flp=true （终止端）：下沿固定在 -strip_w/2，上沿向下靠拢
//                         → 尖头指向 -Z（螺旋后退）方向
//   两端互为镜像，正好对应动画中两个端头方向相反的效果
//
//   X = 径向，Y = 轴向
// ============================================================
function sec(w, t, c, flp) =
    let(y_top = flp ? (-strip_w/2 + w) : ( strip_w/2    ),
        y_bot = flp ? (-strip_w/2    ) : ( strip_w/2 - w),
        cx    = min(c, t * 0.45),
        cy    = min(c, w * 0.35))
    [
        [-t/2,      y_bot      ],   // 内侧-下
        [-t/2,      y_top      ],   // 内侧-上
        [ t/2 - cx, y_top      ],   // 外侧-上 倒角起
        [ t/2,      y_top - cy ],   // 外侧-上 倒角终
        [ t/2,      y_bot + cy ],   // 外侧-下 倒角终
        [ t/2 - cx, y_bot      ],   // 外侧-下 倒角起
    ];

// ============================================================
// ===== 螺旋手环主模块 =====
// ============================================================
module spiral_bracelet() {
    for (i = [0 : N - 2]) {
        a0 = i       * 360 / seg;
        a1 = (i + 1) * 360 / seg;
        z0 = i       * pitch / seg;
        z1 = (i + 1) * pitch / seg;

        w0 = strip_w * sw(i);
        w1 = strip_w * sw(i + 1);
        c0 = chamfer * sw(i);
        c1 = chamfer * sw(i + 1);

        // 起始端（i < ts）：flp=false（上沿固定）
        // 终止端（i > N-2-ts）：flp=true（下沿固定）
        flp0 = (i      > N - 2 - ts);
        flp1 = ((i + 1) > N - 2 - ts);

        hull() {
            translate([mid_r * cos(a0), mid_r * sin(a0), z0])
                rotate([0, 0, a0])
                    rotate([90, 0, 0])
                        linear_extrude(0.01, center = true)
                            polygon(sec(w0, strip_t, c0, flp0));

            translate([mid_r * cos(a1), mid_r * sin(a1), z1])
                rotate([0, 0, a1])
                    rotate([90, 0, 0])
                        linear_extrude(0.01, center = true)
                            polygon(sec(w1, strip_t, c1, flp1));
        }
    }
}

// ============================================================
// ===== 执行 =====
// ============================================================
color("Silver", 0.95)
    spiral_bracelet();

echo(str("内径 = ", inner_radius*2, " mm  腕围≈", round(inner_radius*2*PI), " mm"));
echo(str("外径 = ", (inner_radius+strip_t)*2, " mm"));
echo(str("条带 ", strip_t, "mm厚 × ", strip_w, "mm宽  倒角 ", chamfer, "mm"));
echo(str("螺距 = ", pitch, "mm  圈间隙 = ", gap, "mm  圈数 = ", turns));
echo(str("端头梯形短边 = ", strip_w*taper_end_ratio, "mm  渐变弧度 = ", taper_deg, "°"));
echo(str("总高度 = ", turns*pitch, "mm"));
