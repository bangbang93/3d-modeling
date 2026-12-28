// ============================================================
//  弧形工位掌托 — Desk Palm Rest
//  参数化 OpenSCAD 模型
//  嵌入 L 形工位内角的弧形凹口，顶面与桌面齐平，承托手腕/小臂
// ============================================================
//
//  俯视（示意，不按比例；与桌子设计图同向：后半部分在上、右臂在右；█ 桌面，░ 掌托）：
//  坐标原点在内角虚拟尖角 ▼，后半部分在 +y、右臂在 +x，使用者在左下。
//
//                     ▼ 虚拟尖角
//   ████████████████████████
//   ████████████████████████
//   ████████████████████████   ← 后半部分下边 y=0
//          ░░░░░████████████   ← 左端落在 y=0 上，距角点 side_l
//           ░░░░░░██████████   ← 圆头嵌在内角圆弧里
//             ░░░░░█████████
//              ░░░░░████████
//               ░░░░████████
//                ░░█████████
//                 ░█████████   ← 尾巴沿右臂内边 x=0，距角点 side_r
//                  █████████
//
//  内角两条直边（y=0 与 x=0）互成 90°，用半径 corner_r 的四分之一圆弧过渡
//  （圆心 (-corner_r, -corner_r)，落在使用者一侧）。掌托 = 桌沿与前沿围出的
//  区域：后侧沿桌沿（圆弧 + 两段直边，各留 clr 间隙）；前沿两端分别落在
//  两条直边上，到虚拟尖角的距离为 side_l / side_r，两者不等时一边长一边短。
//  前沿是过两端的一段圆弧，中点向使用者方向鼓出 front_bulge（0 = 直线）。
//
//  掌托厚度 = 桌面厚度，嵌入后顶面齐平；前沿顶面倒 edge_r 圆角（分层逐层收窄，
//  无需支撑）。掌托下方悬空，须在 clr 间隙内贴双面胶/VHB 固定在桌沿上。
//  打印姿态：正放（顶面朝上），绕 z 转 atan(side_r/side_l) 让直前沿水平落在床的前沿，
//  圆头朝上；宽度 = 前沿弦长减两端圆角，须 ≤ 打印床（P1S 256）。
//  part = "fit_test" 输出同一轮廓的薄片，先验证 corner_r / clr 再打整件。

// ===== 工位参数（按桌子设计图）=====

desk_w       = 1350;  // mm 桌面总宽
desk_back_d  = 650;   // mm 后半部分进深
desk_arm_w   = 410;   // mm 右臂宽度
desk_arm_len = 1400;  // mm 右臂总长
corner_r     = 130;   // mm 内角圆弧半径
desk_t       = 25;    // mm 桌面厚度

// ===== 掌托参数 =====

side_l      = 170;    // mm 左侧长度：前沿左端沿 y=0 到虚拟尖角的距离
side_r      = 260;    // mm 右侧长度：前沿右端沿 x=0 到虚拟尖角的距离；直前沿水平打印时宽度 ≈ 弦长 − 70，P1S 上限约 268
front_bulge = 0;      // mm 前沿中点向使用者方向的鼓出量；0 = 直线
front_r     = 20;     // mm 前沿两角的平面圆角半径
edge_r      = 10;     // mm 前沿顶面圆角半径

// ===== 配合参数 =====

clr = 0.3;            // mm 掌托与桌沿各配合面的单边间隙（贴 1mm VHB 时改 1.0）

// ===== 预览开关 =====

part       = "assembly";  // "assembly" 装配预览 / "fit_test" 薄片试配 / "print" 打印姿态
fit_test_t = 5;           // mm 试配薄片厚度

// ===== 内部派生尺寸 =====

_edge_l_avail = desk_w - desk_arm_w;          // 左直边自虚拟尖角起的可用长度
_edge_r_avail = desk_arm_len - desk_back_d;   // 右直边自虚拟尖角起的可用长度

_PL    = [-side_l, 0];                        // 前沿左端
_PR    = [0, -side_r];                        // 前沿右端
_mid   = (_PL + _PR) / 2;
_chord = norm(_PR - _PL);
_dir   = (_PR - _PL) / _chord;                // 弦方向，P_L → P_R
_nrm   = [-_dir[1], _dir[0]];                 // 弦的法向，指向桌面一侧
_Rf    = (_chord * _chord / 4 + front_bulge * front_bulge) / (2 * front_bulge);
_Cf    = _mid + (_Rf - front_bulge) * _nrm;   // 前沿圆弧圆心
_apex  = [-corner_r * (1 - 1 / sqrt(2)), -corner_r * (1 - 1 / sqrt(2))];  // 桌沿圆弧离虚拟尖角最近的点
_back_far = max(norm([-corner_r, 0] - _Cf), norm([0, -corner_r] - _Cf), norm(_apex - _Cf));
_chord_d  = side_l * side_r / _chord;         // 弦到虚拟尖角的距离
_edge_steps = 8;                              // 顶面圆角分层数
_print_rot  = atan(side_r / side_l);          // ° 绕 z 转此角后前沿弦线水平、朝向床前沿

assert(corner_r > 0 && desk_t > edge_r, "corner_r 须为正且 desk_t > edge_r");
assert(side_l + front_r < _edge_l_avail && side_r + front_r < _edge_r_avail,
       "side 超出桌沿直边的可用长度");
assert(front_bulge >= 0, "front_bulge 不能为负");
assert(_chord_d > norm(_apex) + front_r + edge_r + clr, "side 过小：前沿与内角圆弧之间放不下圆角");
assert(front_bulge < 0.05 || _Rf - edge_r > _back_far,
       "front_bulge 太小：前沿圆弧顶面倒角会切到后侧，请加大 front_bulge 或改为 0");

// ============================================================
// ===== 模块定义 =====
// ============================================================

// 桌沿围出的使用者空间（未扣间隙）：
//   圆心 (-corner_r, -corner_r) 的圆角圆，加上沿 y=0 向左、沿 x=0 向下延伸的两块
module desk_free_area() {
    big = 1000;
    union() {
        translate([-corner_r, -corner_r]) circle(r = corner_r, $fn = 96);
        translate([-big, -big]) square([big - corner_r, big]);
        translate([-big, -big]) square([big, big - corner_r]);
    }
}

// 桌面轮廓（装配预览用）：后半部分 + 右臂 + 内角圆弧补料
module desk_top() {
    union() {
        translate([-_edge_l_avail, 0]) square([desk_w, desk_back_d]);
        translate([0, desk_back_d - desk_arm_len]) square([desk_arm_w, desk_arm_len]);
        difference() {
            translate([-corner_r, -corner_r]) square([corner_r, corner_r]);
            translate([-corner_r, -corner_r]) circle(r = corner_r, $fn = 96);
        }
    }
}

// 前沿一侧的边界（掌托所在的一侧），recede 为前沿向桌面方向后退量：
//   鼓出时是前沿圆弧所在的圆（后退 = 同心缩小），否则是弦靠桌面一侧的半平面
module front_area(recede) {
    big = 2000;
    if (front_bulge < 0.05) {
        p0 = _PL + recede * _nrm;
        p1 = _PR + recede * _nrm;
        polygon([p0, p1, p1 + big * _nrm + big * _dir, p0 + big * _nrm - big * _dir]);
    } else {
        translate(_Cf) circle(r = _Rf - recede, $fn = 180);
    }
}

// 掌托平面轮廓 = 使用者空间向内收 clr 后与前沿边界求交，再把两角倒圆
module palm_2d(recede) {
    offset(r = front_r, $fn = 96)
        offset(delta = -front_r)
            intersection() {
                offset(delta = -clr) desk_free_area();
                front_area(recede);
            }
}

// 前沿顶面圆角：从 desk_t-edge_r 到 desk_t 分层，每层前沿后退一点，相邻两层 hull
module _slice(z, recede) {
    translate([0, 0, z]) linear_extrude(0.01) palm_2d(recede);
}

module top_fillet() {
    base = desk_t - edge_r;
    for (k = [0 : _edge_steps - 1])
        let(a0 = k * 90 / _edge_steps, a1 = (k + 1) * 90 / _edge_steps)
        hull() {
            _slice(base + edge_r * sin(a0), edge_r * (1 - cos(a0)));
            _slice(base + edge_r * sin(a1), edge_r * (1 - cos(a1)));
        }
}

module palm_rest() {
    union() {
        linear_extrude(desk_t - edge_r) palm_2d(0);
        if (edge_r > 0) top_fillet();
    }
}

// 打印姿态：绕 z 转到直前沿水平、位于床前沿
module print_pose() {
    rotate([0, 0, _print_rot]) children();
}

// 装配预览：只显示内角附近一圈桌面
module assembly() {
    color("Grey", 0.6)
        linear_extrude(desk_t)
            intersection() {
                desk_top();
                translate([-400, -450]) square([700, 700]);
            }
    color("SteelBlue", 0.95) palm_rest();
}

// ============================================================
// ===== 执行入口 =====
// ============================================================

echo(str("掌托：左端 ", side_l, " mm, 右端 ", side_r, " mm（到虚拟尖角）, 前沿弦长 ",
         round(_chord), " mm, 厚 ", desk_t, " mm"));

if (part == "assembly") {
    assembly();
} else if (part == "fit_test") {
    print_pose() linear_extrude(fit_test_t) palm_2d(0);
} else {
    print_pose() palm_rest();
}
