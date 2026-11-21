// =============================================================================
// PooPing — Compact Development Tripod Mount (~30 g PETG, ~30 min print!)
// =============================================================================
// Quick, temporary, zero-modification tripod adapter using your EXISTING M5
// splice bolt holes on Segment 1 + Segment 2 (20.0 mm pitch) and a precision
// 3D-printed internal 1/4"-20 UNC female tripod thread (zero imperial nuts needed!).
//
// Calibrated from your caliper measurements & fit check:
//   - Tripod threaded stud (IMG_0863/0864): Standard 1/4"-20 UNC camera thread
//     (6.35 mm major OD, ~4.9 mm minor root dia, 1.27 mm / 20 TPI pitch, 7.9 mm tall)
//   - Segment 1 + Segment 2 splice pitch: 20.0 mm (Y = 130 & 150 mm)
//   - Concrete lid gap (Seg 1 Bottom Arm to Seg 3 rails): 54.1 mm
//
// Two small support-free parts (102 x 74 x 24 mm plate, ~30 g total):
//   1. tripod_splice_foot (74 x 34 x 13 mm, ~18 g):
//      Bolts directly underneath Segment 2 using the EXISTING 2x M5 splice bolts
//      (works with M5x25, M5x30, or M5x35 bolts!) and threads directly onto your
//      tripod's 1/4"-20 stud (9.5 mm blind thread depth -> full 7.9 mm engagement
//      so the flat base cinches tight against the aluminum shoulder!).
//   2. lid_gap_prop (49 x 54.1 x 24 mm, ~12 g, optional):
//      Tiny clip-on 54.1 mm spacer that snaps between Segment 1 Bottom Arm and
//      Segment 3's rails right above the tripod stud (0 screws!) so main_enclosure
//      sits 100% level without flexing Segment 1's C-spine.
//
// Bambu Studio Tip:
//   - Use 0.16 mm (or 0.12 mm) layer height and 5-6 wall loops for crisp, rock-solid
//     1/4"-20 printed threads! Zero supports required.
// =============================================================================

/* [Part Selection] */
// Print both parts together (~30 min) or just the tripod foot alone (~18 min)
part_to_render = "both"; // [both:Tripod Foot + 54.1mm Prop Spacer, foot:Tripod Foot Only, prop:54.1mm Prop Spacer Only]

/* [Calibrated Tripod & PooPing Dimensions] */
// Radial FDM clearance for printed internal 1/4"-20 UNC thread (0.25mm works great on Bambu Lab A1 PETG; increase to 0.30 if tight)
thread_clearance = 0.25; // [0.15:0.05:0.40]
// Threaded blind hole depth (9.5mm gives +1.6mm relief above the 7.9mm stud so base cinches flat on aluminum shoulder)
thread_depth = 9.5;
// Existing Segment 1 + Segment 2 M5 splice bolt pitch (Y = 130 & 150mm)
splice_pitch = 20.0;
// Concrete lid thickness gap between Segment 1 Bottom Arm and Segment 3 rails
lid_thickness = 54.1;

/* [Hidden] */
$fn = 64;

module rbox(l, w, h, r) {
    safe_r = max(0.5, min(r, min(l, w) / 2.0 - 0.1));
    hull() {
        for (x = [-l/2 + safe_r, l/2 - safe_r])
            for (y = [-w/2 + safe_r, w/2 - safe_r])
                translate([x, y, 0])
                    cylinder(r = safe_r, h = h);
    }
}

// Pure native OpenSCAD 100%-manifold right-handed internal 1/4"-20 UNC thread cutter
// (6.35mm nominal major dia, 4.976mm minor dia, 1.270mm pitch, 60-deg flanks + FDM radial clearance)
module quarter_20_thread_cutter(depth = 9.5, clr = 0.25) {
    pitch = 25.4 / 20.0;                   // 1.270 mm (20 TPI)
    r_maj = 6.35 / 2.0 + clr;              // 3.425 mm (6.85 mm dia at clr = 0.25)
    r_min = 4.976 / 2.0 + clr * 0.9;       // 2.713 mm (5.43 mm bore dia at clr = 0.25)
    r_in  = r_min - 0.15;                  // Buried cleanly inside core bore cylinder
    seg_per_turn = 32;
    turns = ceil((depth + 3.0) / pitch);
    steps = turns * seg_per_turn;

    // 4-point trapezoidal thread groove profile (r, dz) -> ~28.6-deg flanks, 0.06*P separation between turns
    prof = [
        [r_in,  0.00 * pitch],
        [r_maj, 0.37 * pitch],
        [r_maj, 0.57 * pitch],
        [r_in,  0.94 * pitch]
    ];

    pts = [
        for (i = [0 : steps])
            let(a = i * 360.0 / seg_per_turn, z0 = i * pitch / seg_per_turn)
            for (p = prof)
                [p[0] * cos(a), p[0] * sin(a), z0 + p[1]]
    ];

    // All faces strictly clockwise when viewed from outside (OpenSCAD polyhedron manifold spec)
    side_faces = [
        for (i = [0 : steps - 1])
            let(b = 4 * i, n = 4 * (i + 1))
            for (k = [0 : 3])
                let(k2 = (k + 1) % 4)
                for (tri = [0, 1])
                    tri == 0 ? [b + k, b + k2, n + k2] : [b + k, n + k2, n + k]
    ];

    e = 4 * steps;
    faces = concat(
        [[0, 3, 2], [0, 2, 1]],
        side_faces,
        [[e + 0, e + 1, e + 2], [e + 0, e + 2, e + 3]]
    );

    union() {
        // Core minor bore + clipped helical thread groove (Z = -0.5 .. depth)
        intersection() {
            translate([0, 0, -0.5])
                cylinder(r = r_maj + 1.0, h = depth + 0.5);
            union() {
                translate([0, 0, -1.0])
                    cylinder(r = r_min, h = depth + 1.0);
                translate([0, 0, -1.5])
                    polyhedron(points = pts, faces = faces, convexity = 10);
            }
        }

        // 45-deg bottom lead-in countersink chamfer (Z = -0.1 .. 1.3mm) for effortless cross-thread-free entry
        translate([0, 0, -0.1])
            cylinder(d1 = 2 * r_maj + 0.8, d2 = 2 * r_min - 0.2, h = 1.4);
    }
}

// =============================================================================
// PART 1: Bolt-On Tripod Splice Foot (74 x 34 x 13 mm, ~18 g)
// Prints flat on Z = 0 (tripod bearing face on bed, Segment 2 mating face on top).
// 100% symmetric left-to-right; direct 1/4"-20 female thread requires ZERO nuts!
// =============================================================================
module tripod_splice_foot() {
    foot_w = 34.0;
    foot_l = 74.0;  // Y ∈ [-40, +34]: 1/4"-20 tripod socket at Y=-24, Splice bolts at Y=+2 & +22
    foot_h = 13.0;  // 9.5mm blind thread depth + 3.5mm solid closed top ceiling
    cbore_h = 5.5;  // Recesses M5 socket bolt head flush; leaves 7.5mm solid flange (works with M5x25, M5x30, M5x35!)

    difference() {
        // Main body shifted so Y spans [-40, +34]
        translate([0, -3.0, 0])
            rbox(foot_w, foot_l, foot_h, 4.0);

        // 1. Direct printed internal 1/4"-20 UNC camera tripod thread at (X = 0, Y = -24mm, Z = 0..9.5mm)
        translate([0, -24.0, 0])
            quarter_20_thread_cutter(depth = thread_depth, clr = thread_clearance);

        // 2. Two M5 splice bolt holes at exact 20.0mm pitch (Y = +2.0 & +22.0mm)
        //    Uses sequential bridging counterbores (zero supports!) so bolt heads sit flush above tripod head
        for (y_b = [2.0, 2.0 + splice_pitch]) {
            translate([0, y_b, -0.1])
                cylinder(d = 10.4, h = cbore_h + 0.1);
            // 2-stage support-free bridging over the 10.4mm counterbore
            translate([0, y_b, cbore_h + 0.1])
                cube([10.4, 5.4, 0.3], center = true);
            translate([0, y_b, cbore_h + 0.35])
                cube([5.4, 5.4, 0.3], center = true);
            translate([0, y_b, cbore_h + 0.4])
                cylinder(d = 5.4, h = foot_h - cbore_h + 1.0);
        }
    }
}

// =============================================================================
// PART 2: Snap-In 54.1mm Leveling Prop Spacer (~12 g, optional)
// Clips between Segment 1 Bottom Arm (34..37.5mm wide w/ Side Cap) and Segment 3
// rails (41mm wide) right above the tripod stud so main_enclosure stays 100% level!
// Prints lying flat on its 24mm thickness -> 100% support-free!
// =============================================================================
module lid_gap_prop() {
    prop_t = 24.0;          // Thickness along Y_w (printed as Z height on build plate)
    bot_inner_w = 38.6;     // Clears Segment 1 Bottom Arm (34mm bare, 37.5mm with Side Armor Cap)
    top_inner_w = 42.4;     // Clears Segment 3 concrete-resting rails (41.0mm outer span)
    lip_w = 3.5;
    lip_h = 3.2;
    col_w = 44.0;
    bot_outer_w = bot_inner_w + 2 * lip_w; // 45.6mm
    top_outer_w = top_inner_w + 2 * lip_w; // 49.4mm

    // Center X = X_w, Y = Z_w shifted to [0, lid_thickness] (0 = Seg 1 Bottom Arm top, 54.1 = Seg 3 rail bottom)
    // Offset bottom cradle +1.75mm in X so it centers cleanly over Seg 1 + Side Cap (X_w ∈ [-17.0, +20.5] -> center +1.75!)
    bot_cx = 1.75;

    difference() {
        union() {
            // Main hollow H-column spanning exact lid_thickness (54.1mm)
            translate([0, lid_thickness / 2.0, 0])
                rbox(col_w, lid_thickness, prop_t, 3.0);

            // Bottom retaining cradle lips (extend 3.2mm below Y = 0 to hug Segment 1 Bottom Arm + Side Cap)
            translate([bot_cx, -lip_h / 2.0 + 1.0, 0])
                rbox(bot_outer_w, lip_h + 2.0, prop_t, 1.5);

            // Top retaining cradle lips (extend 3.2mm above Y = 54.1 to hug Segment 3's 41mm rails)
            translate([0, lid_thickness + lip_h / 2.0 - 1.0, 0])
                rbox(top_outer_w, lip_h + 2.0, prop_t, 1.5);
        }

        // Cut bottom cradle opening (leaves exact Y = 0 bearing seat for Segment 1 Bottom Arm)
        translate([bot_cx, -lip_h / 2.0 - 0.5, -1.0])
            rbox(bot_inner_w, lip_h + 1.0, prop_t + 2.0, 1.0);

        // Cut top cradle opening (leaves exact Y = 54.1 bearing seat for Segment 3 rails)
        translate([0, lid_thickness + lip_h / 2.0 + 0.5, -1.0])
            rbox(top_inner_w, lip_h + 1.0, prop_t + 2.0, 1.0);

        // Weight-saving hollow core cutout (leaves strong 6.5mm perimeter walls -> ~12g print!)
        translate([0, lid_thickness / 2.0, -1.0])
            rbox(col_w - 13.0, lid_thickness - 13.0, prop_t + 2.0, 3.0);
    }
}

// =============================================================================
// Plate Layout (102 x 74 mm total, 18.3 mm spacing)
// =============================================================================
if (part_to_render == "both") {
    translate([-30.0, 0, 0])
        tripod_splice_foot();
    translate([30.0, -lid_thickness / 2.0, 0])
        lid_gap_prop();
} else if (part_to_render == "foot") {
    tripod_splice_foot();
} else if (part_to_render == "prop") {
    translate([0, -lid_thickness / 2.0, 0])
        lid_gap_prop();
}
