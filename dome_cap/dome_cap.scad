// ============================================================
//  圆顶端盖 — Dome Cap
//  参数化 OpenSCAD 模型：球顶盖 + 锯齿裙边；内腔为球面碗，
//  碗口外依次是加强环、带径向筋的环形槽和裙边，三者底面共面；
//  碗底平板向下伸出带盲孔的中心管
//  打印姿态：开口朝下，平底贴床；碗内的中心管与碗底平板需加支撑
// ============================================================

// ===== 整体 =====

outer_d = 64;        // mm  最大外径（齿尖，配合尺寸）
total_h = 32;        // mm  总高（配合尺寸）
skirt_h = 3.5;       // mm  裙边圆柱段高度

// ===== 锯齿裙边 =====

serration_count = 200;   // 个  沿圆周均布的 V 形槽
serration_depth = 0.35;  // mm  槽深（单边）
serration_open  = 0.5;   //     槽口宽占齿距的比例（齿尖圆处）

// ===== 中心管（配合尺寸）=====

tube_od      = 10.5;     // mm  中心管外径
tube_id      = 6.1;      // mm  盲孔内径（原件 5.7；FDM 孔会收缩，故放大 0.4）
tube_h       = 9;        // mm  中心管高（自碗底平板起算）
tube_fillet  = 0.8;      // mm  根部加强圆角（以圆锥近似）
bore_chamfer = 0.5;      // mm  孔口倒角

// ===== 内腔 =====

wall       = 2.4;        // mm  裙边 / 加强环 / 环形槽顶壁厚
bowl_r     = 24.3;       // mm  碗口半径
bowl_straight_h = 5.5;   // mm  碗口圆柱段高度（= 球面碗球心高度）
pad_z      = 28.5;       // mm  碗底平板高度
rib_count  = 6;          // 根  环形槽内径向筋数量
rib_t      = 1.0;        // mm  筋厚

// ===== 球顶标记 =====

top_mark_d = 15;         // mm  球顶浅环槽直径（中线）
top_mark_w = 0.8;        // mm  浅环槽宽度
top_mark_h = 0.3;        // mm  浅环槽深度（槽中线处）

// ===== 预览开关 =====

show_cutaway = false;    // true=半剖预览内腔 / false=完整零件
$fn = 180;

// ===== 内部派生尺寸 =====

_outer_r      = outer_d / 2;
_cap_h        = total_h - skirt_h;
_dome_r       = (pow(_outer_r, 2) + pow(_cap_h, 2)) / (2 * _cap_h);  // 过裙边顶缘与球顶的球半径
_dome_cz      = total_h - _dome_r;                                   // 球心高度
_root_r       = _outer_r - serration_depth;
_groove_r_in  = bowl_r + wall;
_groove_r_out = _outer_r - wall;
_roof_r       = _dome_r - wall;                                      // 环形槽顶球面半径，与球顶同心
_pad_r        = sqrt(pow(bowl_r, 2) - pow(pad_z - bowl_straight_h, 2));
_mark_bottom_z = _dome_cz + sqrt(pow(_dome_r, 2) - pow(top_mark_d / 2, 2)) - top_mark_h;

// ===== 辅助模块 =====

function _arc(r, cz, a0, a1, n) =
    [for (a = [a0:(a1 - a0) / n:a1]) [r * cos(a), cz + r * sin(a)]];

// 回转剖面 (r, z)：自碗口沿内腔上行，经轴心到球顶，再沿球面与裙边下行回开口平面
function _profile() =
    let (
        pad_a    = asin((pad_z - bowl_straight_h) / bowl_r),
        skirt_a  = asin((skirt_h - _dome_cz) / _dome_r)
    )
    concat(
        [[bowl_r, 0]],
        _arc(bowl_r, bowl_straight_h, 0, pad_a, 48),
        [[0, pad_z]],
        _arc(_dome_r, _dome_cz, 90, skirt_a, 96),
        [[_outer_r, 0]]
    );

// 把子实体限制在环形槽顶球面以内，使槽顶与筋顶随壁厚等距
module _under_roof(r = _roof_r)
    intersection() {
        children();
        translate([0, 0, _dome_cz]) sphere(r = r);
    }

// 沿裙边全高刻出均布的轴向 V 形槽，槽在开口平面一端敞开
module serrations() {
    pitch_a = 360 / serration_count;
    half_w  = _outer_r * PI * (pitch_a / 360) * serration_open / 2;
    r_out   = _outer_r + 0.5;
    for (i = [0:serration_count - 1])
        rotate([0, 0, i * pitch_a])
            translate([0, 0, -0.5])
                linear_extrude(height = skirt_h + 0.5)
                    polygon([[_root_r, 0],
                             [r_out, -(r_out - _root_r) * half_w / serration_depth],
                             [r_out, (r_out - _root_r) * half_w / serration_depth]]);
}

module trough() {
    _under_roof()
        difference() {
            cylinder(r = _groove_r_out, h = total_h);
            translate([0, 0, -1]) cylinder(r = _groove_r_in, h = total_h + 2);
        }
}

module ribs() {
    for (i = [0:rib_count - 1])
        rotate([0, 0, i * 360 / rib_count])
            _under_roof(r = _roof_r + 0.2)
                translate([_groove_r_in - 0.5, -rib_t / 2, 0])
                    cube([_groove_r_out - _groove_r_in + 1, rib_t, total_h]);
}

module center_tube() {
    translate([0, 0, pad_z - tube_h])
        cylinder(d = tube_od, h = tube_h + 0.01);
    translate([0, 0, pad_z - tube_fillet])
        cylinder(d1 = tube_od, d2 = tube_od + 2 * tube_fillet, h = tube_fillet);
}

module bore() {
    z0 = pad_z - tube_h;
    translate([0, 0, z0 - 1]) cylinder(d = tube_id, h = tube_h + 1.01);
    translate([0, 0, z0 - 0.01])
        cylinder(d1 = tube_id + 2 * bore_chamfer, d2 = tube_id, h = bore_chamfer + 0.01);
}

module top_mark() {
    translate([0, 0, _mark_bottom_z])
        difference() {
            cylinder(d = top_mark_d + top_mark_w, h = 2);
            translate([0, 0, -0.01]) cylinder(d = top_mark_d - top_mark_w, h = 2.02);
        }
}

// ============================================================
// ===== 整件 =====
// ============================================================

// 先挖槽刻齿再补筋：筋若并入主体后再开槽会被一并挖掉；
// 筋顶用略大的球面裁切，使其顶面没入槽顶实体而不是与之重合
module dome_cap() {
    difference() {
        union() {
            difference() {
                union() {
                    rotate_extrude() polygon(_profile());
                    center_tube();
                }
                trough();
                serrations();
            }
            ribs();
        }
        bore();
        top_mark();
    }
}

// ============================================================
// ===== 执行入口 =====
// ============================================================

if (show_cutaway) {
    difference() {
        dome_cap();
        translate([-outer_d, 0, -1]) cube([2 * outer_d, outer_d, total_h + 2]);
    }
} else {
    dome_cap();
}
