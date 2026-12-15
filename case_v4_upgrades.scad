/*
 * PooPing v4 Upgrades — Compact Single-Plate Sensor Cup & XPS Flange Add-On
 *
 * Designed as a 100% drop-in upgrade for existing case_v2 / case_v3 prints (ZERO re-printing
 * of main_enclosure, solar_shield, c_clamp_arm, pvc_tripod_hub, or pvc_bottom_sensor_head!).
 *
 * Fits BOTH support-free PETG parts onto ONE compact Bambu Lab A1 plate (~126 x 154 mm, ~45 g PETG):
 *   1. sen0311_front_cup_v4     : Anti-capillary proud-horn front cup (replaces sen0311_front_cup via
 *                                 existing 2x M5x25 bolts; 5.2 mm base lets 6.4 mm aluminum piezo tips
 *                                 protrude 1.2 mm proud past 45-deg chamfered collars -> zero 0.425 mm
 *                                 water-pinning trench; 45-deg self-draining body + top drip-breaker lip).
 *   2. xps_baffle_clamp_flange  : Ø96 mm split-collar PETG support flange (1x M5x25 + M5 nut) clamped at
 *                                 Z = -14 cm underneath a simple 2-cut Ø590 x 50 mm closed-cell XPS disc
 *                                 (Z = -9..-14 cm, wrist-deep below pvc_tripod_hub; >10 kg grip for ~200 g disc).
 *
 * Bambu Lab A1 Slicer Settings (0 supports):
 *   White/grey PETG, Split -> To Objects, 0.20 mm layers, 4-5 wall loops, 5 top/bottom shells,
 *   25% Gyroid infill, 0 supports, 5 mm outer brim only.
 *
 * Extra hardware required: 1x M5x25 mm stainless bolt + 1x M5 hex nut (cup reuses existing 2x M5x25).
 */

/* [Render Selection] */
part_to_render = "plate_v4_upgrades"; // [plate_v4_upgrades:Single Upgrade Plate (Cup v4 + XPS Flange), sensor_cup_v4:SEN0311 Anti-Capillary Proud-Horn Cup v4, xps_flange:Ø96mm XPS Pipe Support Flange]

/* [PVC Pipe & Fastener Calibration (Shared with case_v3.scad)] */
// Rigid PVC-U electrical conduit outer diameter (AKS Zielonka RLM 20 = 20.0 mm OD)
pvc_pipe_od = 20.0; // [16.0:0.1:26.0]
// Snug slip-fit socket bore before M5 split pinch clamp tightens (20.0 + 0.4 = 20.4 mm)
pvc_socket_clearance = 0.4;

/* [SEN0311 Ultrasonic Sensor Head (Caliper-Calibrated, Shared with case_v3.scad)] */
horn_d_v4 = 18.2;           // 17.55 mm transducer cylinder + 0.325 mm/side clearance at bezel seat
bezel_d = 23.6;             // 22.5 mm outer rubber bezel counterbore
bezel_depth = 4.2;          // Compresses 4.4 mm rubber bezel by 0.2 mm for H2S/water seal
horn_spacing = 34.25;       // Center-to-center transducer pitch
sensor_body_l = 63.9;       // 63.1 mm body + 0.8 mm clearance
sensor_body_w = 30.3;       // 29.5 mm body + 0.8 mm clearance
sensor_box_h = 13.6;        // 12.6 mm body + 1.0 mm margin
sensor_ear_pitch = 72.6;    // Mounting ear hole pitch
sensor_ear_span = 85.2;     // 84.2 mm overall ear span + 1.0 mm clearance
sensor_ear_w = 14.6;
sensor_ear_step_h = 9.2;    // Supports ears inside enclosed pockets
cable_boss_w = 11.0;        // 9.9 mm strain-relief boss + 1.1 mm clearance
cable_boss_protrusion = 3.7;// 3.2 mm boss depth + 0.5 mm clearance
// 5.2 mm base vs 6.4 mm transducer length -> 1.2 mm PROUD aluminum piezo faces + 1.0 mm 45-deg bezel lip!
bracket_base_h_v4 = 5.2;
standoff_pitch = 110.0;     // 2x M5 sensor clamping bolt pitch (exact match with pvc_bottom_sensor_head)

/* [XPS Flange Parameters] */
xps_flange_d = 96.0;        // Broad Ø96 mm support pad for 50 mm closed-cell XPS disc

/* [Hidden] */
$fn = 64;
m5_nut_d = 9.4;             // DIN 934 M5 hex nut across corners (+0.2 mm clearance)

// Rounded box helper with safe radius clamping
module rbox(l, w, h, r) {
    safe_r = max(0.5, min(r, min(l, w) / 2 - 0.1));
    hull() {
        for (x = [-l/2 + safe_r, l/2 - safe_r])
            for (y = [-w/2 + safe_r, w/2 - safe_r])
                translate([x, y, 0])
                    cylinder(r = safe_r, h = h);
    }
}

module sen0311_collar_outer(h_val, expand = 0.0) {
    collar_outer_l = sensor_body_l + 8.0 + 2 * expand; // 71.9
    collar_outer_w = sensor_body_w + 8.0 + 2 * expand; // 38.3
    ear_outer_l = sensor_ear_span + 6.0 + 2 * expand;  // 91.2
    ear_outer_w = sensor_ear_w + 7.2 + 2 * expand;     // 21.8

    union() {
        rbox(collar_outer_l, collar_outer_w, h_val, 4.5 + expand);
        rbox(ear_outer_l, ear_outer_w, h_val, 4.0 + expand);
    }
}

// =============================================================================
// 1. SEN0311 ANTI-CAPILLARY PROUD-HORN FRONT CUP v4 (Drop-In 2x M5x25 Swap!)
//    - Prints flat on Z = 0 with 0 supports (<= 45-deg self-draining facets everywhere).
//    - 5.2 mm base height + 4.2 mm rubber bezel compression + 1.0 mm 45-deg outward-flaring lip
//      eliminates the v3 0.425 mm x 2.2 mm capillary crevice and pushes the Ø17.55 mm aluminum
//      piezo tips 1.2 mm PROUD below the PETG face.
//    - Replaces the wide flat 126 x 42 mm horizontal shelf with a narrow 45-deg pitched hull +
//      sleek 14 mm M5 lug arms + 3.2 mm outward-flaring top drip-breaker rim.
// =============================================================================
module sen0311_front_cup_v4() {
    cup_h = bracket_base_h_v4 + sensor_box_h; // 18.8 mm (5.8 mm counterbore -> exact 13.0 mm grip for M5x25!)
    cb_depth = 5.8;                           // Keeps exact 13.0 mm clamp grip matching case_v3.scad!

    difference() {
        union() {
            // 1. 45-deg self-draining lower body transition (compact Ø25.6 mm horn pads on Z = 0 -> full collar at Z = 5.2 mm)
            hull() {
                for (x = [-horn_spacing/2, horn_spacing/2])
                    translate([x, 0, 0])
                        cylinder(d = 25.6, h = 1.0);
                translate([0, 0, bracket_base_h_v4])
                    rbox(sensor_body_l + 8.0, sensor_body_w + 8.0, 0.2, 4.5);
            }

            // 2. Enclosed sensor body + ear protective collar (Z = 5.2 .. 18.8 mm)
            translate([0, 0, bracket_base_h_v4])
                sen0311_collar_outer(sensor_box_h, 0.0);

            // 3. 45-deg outward-flaring top perimeter drip-breaker eave (Z = 15.3 .. 18.8 mm, +3.2 mm flare -> 0 supports!)
            //    Stops backplate runoff from wrapping down onto the underside of the cup.
            hull() {
                translate([0, 0, cup_h - 3.5])
                    sen0311_collar_outer(0.2, 0.0);
                translate([0, 0, cup_h - 0.8])
                    sen0311_collar_outer(0.8, 3.2);
            }

            // 4. Compact M5 clamping lugs at 110.0 mm pitch + streamlined 45-deg pitched connecting arms
            //    (Eliminates the flat 126 x 42 mm water-catching shelf of case_v3!)
            for (x_sign = [-1, 1]) {
                x_lug = x_sign * (standoff_pitch / 2);
                x_ear = x_sign * (sensor_ear_span / 2 + 1.0);
                translate([x_lug, 0, 0])
                    cylinder(d = 14.0, h = cup_h);
                hull() {
                    translate([x_lug, 0, 0])
                        cylinder(d = 14.0, h = bracket_base_h_v4);
                    translate([x_ear, 0, bracket_base_h_v4])
                        cylinder(d = 16.0, h = 4.0);
                    translate([x_lug, 0, bracket_base_h_v4])
                        cylinder(d = 14.0, h = 4.0);
                }
            }

            // 5. Printed 2.8 mm ear-registration pins inside ear pockets (aligns SEN0311 ears with 0 M3 screws!)
            for (x = [-sensor_ear_pitch/2, sensor_ear_pitch/2])
                translate([x, 0, bracket_base_h_v4 + sensor_ear_step_h - 0.1]) {
                    cylinder(d = 2.8, h = 2.6);
                    translate([0, 0, 2.6])
                        cylinder(d1 = 2.8, d2 = 1.8, h = 1.0);
                }
        }

        // A. Sensor rectangular body pocket (63.9 x 30.3 mm, Z = 5.2 .. 18.8 mm)
        translate([0, 0, bracket_base_h_v4])
            rbox(sensor_body_l, sensor_body_w, sensor_box_h + 2.0, 2.0);

        // B. Enclosed pockets for the 84.2 mm mounting ears above Z = 14.4 mm
        translate([0, 0, bracket_base_h_v4 + sensor_ear_step_h])
            rbox(sensor_ear_span, sensor_ear_w, sensor_box_h - sensor_ear_step_h + 2.0, 2.0);

        // C. Calibrated -Y cable strain-relief exit (faces -Y toward pvc_bottom_sensor_head boot arch!)
        translate([-cable_boss_w/2, -(sensor_body_w/2 + cable_boss_protrusion), bracket_base_h_v4])
            cube([cable_boss_w, cable_boss_protrusion + 1.0, sensor_box_h + 2.0]);
        translate([-cable_boss_w/2, -(sensor_body_w/2 + 12.0), bracket_base_h_v4 + 1.4])
            cube([cable_boss_w, 12.0, sensor_box_h + 2.0]);

        // D. Continuous 360-deg perimeter neutral-silicone sealant groove on top rim (Z = 17.6 .. 18.8 mm)
        translate([0, 0, cup_h - 1.2])
            difference() {
                sen0311_collar_outer(2.0, -1.2);
                translate([0, 0, -0.5])
                    sen0311_collar_outer(3.0, -2.6);
            }

        // E. Anti-capillary chamfered ultrasonic horn holes (1.0 mm 45-deg outward flare + 4.2 mm bezel seal!)
        for (x = [-horn_spacing/2, horn_spacing/2]) {
            translate([x, 0, -0.1])
                cylinder(d1 = horn_d_v4 + 2.2, d2 = horn_d_v4, h = 1.11);
            translate([x, 0, 0.99])
                cylinder(d = bezel_d, h = bezel_depth + 1.0);
        }

        // F. Two counterbored M5 bolt holes at 110.0 mm pitch (5.8 mm counterbore -> 13.0 mm grip, M5x25 exact!)
        for (x = [-standoff_pitch/2, standoff_pitch/2]) {
            translate([x, 0, -0.1])
                cylinder(d = 10.6, h = cb_depth + 0.1);
            translate([x, 0, cb_depth])
                cube([10.6, 5.4, 0.3], center = true);
            translate([x, 0, cb_depth + 0.25])
                cube([5.4, 5.4, 0.3], center = true);
            translate([x, 0, cb_depth + 0.3])
                cylinder(d = 5.4, h = cup_h);
        }
    }
}

// =============================================================================
// 2. Ø96 mm XPS BAFFLE PIPE SUPPORT FLANGE (1x M5x25, 0 Supports)
//    - Prints flat on Z = 0 (Z = 0 = wide flat bearing face pressing against underside of 50 mm XPS disc!).
//    - Clamps onto Ø20 mm vertical PVC drop pipe at Z = -14 cm underneath the simple Ø590 x 50 mm XPS disc
//      (>10 kg grip for ~200 g disc; 3x 45-deg stiffening gussets at 0°/180°/270° keep disc dead-level
//       while leaving the entire +Y M5x25 bolt & nut insertion corridor 100% unobstructed!).
// =============================================================================
module xps_baffle_clamp_flange() {
    bore_d = pvc_pipe_od + pvc_socket_clearance; // 20.4 mm
    disc_d = xps_flange_d;                       // 96.0 mm
    disc_t = 4.5;
    collar_od = 30.0;
    collar_h = 28.0;                             // Total height Z = 0 .. 28.0 mm
    slot_w = 2.6;
    ear_span_x = 18.0;                           // M5x25 exact!
    ear_proj_y = 26.0;                           // Extends to Y = +26 mm (inside Ø96 mm disc -> seated 100% flat!)
    bolt_z = 16.5;                               // 12 mm above disc face -> easy wrench/socket clearance!

    difference() {
        union() {
            // 1. Broad Ø96 x 4.5 mm XPS support disc (1.0 mm bottom chamfer for clean bed removal)
            cylinder(d1 = disc_d - 2.0, d2 = disc_d, h = 1.0);
            translate([0, 0, 1.0])
                cylinder(d = disc_d, h = disc_t - 1.0);

            // 2. Central Ø30 mm vertical split pinch collar (Z = 0 .. 28.0 mm)
            cylinder(d = collar_od, h = collar_h);

            // 3. Split pinch ears along +Y (seated directly on 4.5 mm disc -> 0 overhangs!)
            translate([0, ear_proj_y / 2.0 + 4.0, (disc_t + collar_h) / 2.0 - 1.0])
                cube([ear_span_x, ear_proj_y - 4.0, collar_h - disc_t + 2.0], center = true);

            // 4. Three 45-deg radial stiffening gussets at 0° (+X), 180° (-X), and 270° (-Y).
            //    (+Y / 90° is already braced by the split pinch boss, and omitting 45°/135° keeps the entire
            //     Y = +20.5 mm M5x25 bolt & nut insertion path 100% open for screw/Allen-key/wrench access!)
            for (ang = [0, 180, 270])
                rotate([0, 0, ang])
                    hull() {
                        translate([disc_d / 2.0 - 4.0, 0, disc_t - 0.5])
                            cube([4.0, 4.5, 1.0], center = true);
                        translate([collar_od / 2.0 - 1.0, 0, disc_t - 0.5])
                            cube([4.0, 4.5, 1.0], center = true);
                        translate([collar_od / 2.0 - 1.0, 0, collar_h - 3.0])
                            cube([4.0, 4.5, 2.0], center = true);
                    }
        }

        // A. Vertical Ø20.4 mm PVC pipe through-bore + top & bottom 1 mm lead-in chamfers
        translate([0, 0, -1.0])
            cylinder(d = bore_d, h = collar_h + 2.0);
        translate([0, 0, -0.1])
            cylinder(d1 = bore_d + 1.6, d2 = bore_d, h = 1.0);
        translate([0, 0, collar_h - 0.9])
            cylinder(d1 = bore_d, d2 = bore_d + 1.6, h = 1.0);

        // B. Vertical 2.6 mm split pinch slot along +Y (cuts cleanly through collar + disc edge for true clamping!)
        translate([0, ear_proj_y / 2.0 + 18.0, collar_h / 2.0])
            cube([slot_w, ear_proj_y + 30.0, collar_h + 4.0], center = true);

        // C. Horizontal M5x25 pinch bolt + anti-spin captive M5 hex nut (60-deg pointed roof at +Z -> 0 overhang!)
        translate([0, 20.5, bolt_z])
            rotate([0, 90, 0]) {
                cylinder(d = 5.4, h = ear_span_x + 4.0, center = true);
                translate([0, 0, ear_span_x / 2.0 - 2.4])
                    cylinder(d = m5_nut_d, h = 4.0, $fn = 6);
            }
    }
}

// =============================================================================
// COMPACT SINGLE UPGRADE PLATE (Bambu Lab A1: 124 x 162 mm, 21 mm gap, ~45 g PETG, 0 supports!)
// =============================================================================
module plate_v4_upgrades() {
    // 1. Anti-Capillary Proud-Horn Cup v4 (top: X in [-62, +62], Y in [+33, +78])
    translate([0.0, 55.0, 0])
        sen0311_front_cup_v4();

    // 2. Ø96 mm XPS Pipe Support Flange (bottom: X in [-48, +48], Y in [-84, +12]; 21 mm gap!)
    translate([0.0, -36.0, 0])
        xps_baffle_clamp_flange();
}

// Render controller
if (part_to_render == "plate_v4_upgrades") {
    plate_v4_upgrades();
} else if (part_to_render == "sensor_cup_v4") {
    sen0311_front_cup_v4();
} else if (part_to_render == "xps_flange") {
    xps_baffle_clamp_flange();
}
