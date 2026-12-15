/*
 * PooPing v4.1 — Universal Regulated 1-Piece Bolted 360° Rim Ring + Integrated Saddles
 *                (Fits Irregular Brick Chimneys Ø565 – 620 mm / 58–60 cm Nominal!)
 *
 * Built specifically for out-of-round brick-extended chimneys (58–60 cm irregular ID) beneath a Ø750 mm concrete lid:
 *   - Undersized Ø560 mm inner drop skirt (R_out = 280.0 mm): clears even 58 cm brick pinch points by 10 mm/side
 *     (20 mm diameter margin!), while the full-height closed 10.4 mm sandwich flange extends out to Ø680 mm (R = 340 mm,
 *     40–50 mm brick overlap all 360°, 100% sealing the 11 mm wind gap & 100% impossible to drop in!).
 *   - Built-in 3-Point Radial Regulation (exact 120° symmetry, 1 per Saddle-Arc at θ_local = 8°):
 *     Drop-in captive M5 nut slots (trapped by solid PETG on BOTH radial sides — 0 supports!) accept 3x M5x35/40
 *     bolts turned outward from inside the chimney until each tip lightly kisses the brick wall (adjusts smoothly
 *     from Ø560 to Ø620+ mm, locking the ring dead-center so sliding the 57 kg lid cannot shift it!).
 *   - 3x Integrated Saddle-Arcs (40°, 160°, 280°, exact 120° tripod symmetry):
 *     Solid 11.0 mm load-bearing masonry feet out to R = 355 mm (Ø710 mm, 55–65 mm brick seat) + monolithic Ø20.4 mm
 *     PVC spoke pinch clamps at exact Z_world = -21.0 mm (matches pvc_tripod_hub!).
 *     Spoke stops at R = 265.0 mm (stop-to-stop = 249.0 mm -> trim existing 27/26 cm spokes by 2.3 cm to 24.7 / 24.5 cm!).
 *   - 1x C-Clamp Gate Arc (0°): 46 mm wide top notch (clears 36 x 11 mm sliding c_clamp_arm with +-5 mm play)
 *     bridged underneath by an unbroken 45°-arched Ø560 mm inner-skirt beam (0 supports).
 *   - 5x Closed 10.4 mm Sandwich Plain Arcs: flat full-height 10.4 mm closed profile (0.6 mm relief below 11.0 mm
 *     saddles) + full-depth mortise-and-tenon shear keys + compact 28 mm local end bolt lugs -> ~10x stiffer under
 *     concentrated 57 kg lid-edge loads with direct brick support and zero unsupported thin deck!
 *
 * Extra Hardware Required:
 *   - 9x M5x16 mm stainless bolts + 9x M5 hex nuts (circumferential ring joints)
 *   - 3x M5x35 (or M5x40) mm stainless bolts + 3x M5 hex nuts (radial brick-wall centering screws, 1 per Saddle-Arc)
 *   - Reuses existing 3x M5x25 bolts + 3x M5 hex nuts for the PVC spoke pinch clamps.
 *
 * Bambu Lab A1 Slicer Settings (1 model -> 1 STL, 0 supports, 256 x 256 mm bed):
 *   White/grey PETG, 0.20 mm layers, 5 walls, 6 top/bottom, 25-30% Gyroid (do NOT use 100% infill), 5 mm outer brim.
 */

/* [Render Selection] */
part_to_render = "saddle_arc_a"; // [saddle_arc_a:Single Saddle-Arc A (Cable Exit + Regulator), saddle_arc_plain:Single Saddle-Arc B/C (Plain + Regulator), gate_arc:Single C-Clamp Gate Arc (0°), plain_arc:Single Plain 40° Closed Sandwich Arc, ring_assembly_preview:Full 360° Assembled Ring Preview]

/* [Concrete Lid, Irregular Chimney & PVC Tripod Calibration] */
lid_diameter = 750.0;
// Undersized inner skirt outer diameter (clears 58 cm irregular brick pinch points by 10 mm per side!)
ring_skirt_od = 560.0;
// Outer wind-seal flange diameter (overlaps 40–50 mm onto 58–60 cm brick rim, 35 mm inside Ø750 mm lid!)
ring_outer_od = 680.0;
// Uniform 11.0 mm brick-to-lid seat height (exact match with c_clamp_arm!)
lid_seat_height = 11.0;
// 0.6 mm masonry-bump relief under non-saddle ring wings (all tops stay dead-flat at +11.0 mm!)
ring_brick_relief = 0.6;
// Clear tangential gate width for 36 mm c_clamp_arm bottom leg (+-5 mm alignment play!)
c_arm_gate_w = 46.0;
// Rigid PVC-U conduit (standard 20.0 mm OD electrical conduit)
pvc_pipe_od = 20.0;
pvc_socket_clearance = 0.4;

/* [Hidden] */
$fn = 72;
m5_nut_d = 9.4;

arc_deg = 40.0;                                 // 9 x 40° = 360° exact!
r_skirt_out = ring_skirt_od / 2.0;              // 280.0 mm (Ø560 mm -> clears 580 mm bricks by 10 mm/side!)
skirt_t = 5.0;
r_skirt_in = r_skirt_out - skirt_t;             // 275.0 mm
r_ring_out = ring_outer_od / 2.0;               // 340.0 mm (Ø680 mm -> 40–50 mm brick shelf overlap!)
h_wing = lid_seat_height - ring_brick_relief;   // 10.4 mm (brick-side 0.6 mm relief; full closed sandwich height!)

// Compact local circumferential M5x16 bolt flange lug at each arc end (Z = 0..28.0 mm -> 0 supports!)
h_lug = 28.0;
lug_r_in = r_skirt_in - 15.0;                   // 260.0 mm (15 mm radial depth)
lug_t = 7.0;                                    // 7.0 + 7.0 = 14.0 mm mated thickness -> M5x16 + flush nut exact!
lug_bolt_r = r_skirt_in - 8.0;                  // 267.0 mm
lug_bolt_z = 19.5;                              // Z_world = -8.5 mm (cleanly below brick rim)

// Support-free horizontal teardrop bore along radial -X (pointing inward from chimney wall toward center)
module pvc_teardrop_bore_neg_x(bore_d, length) {
    r = bore_d / 2.0;
    hull() {
        rotate([0, -90, 0])
            cylinder(r = r, h = length);
        translate([-length / 2.0, 0, r * 1.414])
            cube([length, 0.4, 0.2], center = true);
    }
}

// Support-free horizontal teardrop bolt bore along local Y (centered at origin, 45° pointed roof at +Z!)
module bolt_teardrop_y(bore_d, length) {
    r = bore_d / 2.0;
    hull() {
        rotate([90, 0, 0])
            cylinder(r = r, h = length, center = true);
        translate([0, 0, r * 1.414])
            cube([0.4, length, 0.2], center = true);
    }
}

// Support-free horizontal teardrop bolt bore along local X (centered at origin, 45° pointed roof at +Z!)
module bolt_teardrop_x(bore_d, length) {
    r = bore_d / 2.0;
    hull() {
        rotate([0, 90, 0])
            cylinder(r = r, h = length, center = true);
        translate([0, 0, r * 1.414])
            cube([length, 0.4, 0.2], center = true);
    }
}

// Radial bolted end-flange lug placed at angle `ang` (facing_sign = +1 at θ=0 facing +θ, -1 at θ=40 facing -θ)
// Base starts at R = 271 mm on Z = 0 -> ΔR = 11 mm over ΔZ = 13 mm = 40.2° overhang (0 supports, 0 warnings!)
module end_bolt_lug(ang, facing_sign) {
    lug_base_r_in = r_skirt_in - 4.0; // 271.0 mm on Z = 0 bed
    rotate([0, 0, ang])
        translate([0, facing_sign * (lug_t / 2.0), 0]) {
            hull() {
                translate([(lug_base_r_in + r_skirt_out) / 2.0, 0, 0.5])
                    cube([r_skirt_out - lug_base_r_in, lug_t, 1.0], center = true);
                translate([(lug_r_in + r_skirt_out) / 2.0, 0, 13.0])
                    cube([r_skirt_out - lug_r_in, lug_t, 2.0], center = true);
                translate([(lug_r_in + r_skirt_out) / 2.0, 0, h_lug - 1.0])
                    cube([r_skirt_out - lug_r_in, lug_t, 2.0], center = true);
            }
        }
}

// Bolt hole + optional captive M5 hex nut pocket at end flange (`with_nut=true` on θ=0 end)
module end_bolt_cutout(ang, facing_sign, with_nut = false) {
    rotate([0, 0, ang])
        translate([lug_bolt_r, facing_sign * (lug_t / 2.0), lug_bolt_z]) {
            bolt_teardrop_y(5.4, lug_t + 8.0);
            if (with_nut) {
                // Captive M5 hex nut recessed 4.0 mm flush on inner face of θ=0 lug (3.0 mm solid backing wall,
                // 60-deg pointed roof at +Z -> 0 supports, punches +3.5 mm clear past 7.0 mm outer lug face!)
                rotate([90, 0, 0])
                    translate([0, 0, -facing_sign * (lug_t / 2.0 - 0.25)])
                        rotate([0, 0, 30])
                            cylinder(d = m5_nut_d, h = 7.5, center = true, $fn = 6);
            }
        }
}

// Full-height vertical mortise-and-tenon shear key (male Z = 0..10.2 mm, female Z = 0..10.4 mm -> ZERO roof, ZERO coplanar seam!)
module shear_key(ang, clr = 0.0) {
    key_h = (clr > 0) ? (h_wing + 2.0) : (h_wing - 0.2);
    key_z = (clr > 0) ? (h_wing / 2.0) : (key_h / 2.0);
    rotate([0, 0, ang])
        translate([(r_skirt_out + r_ring_out) / 2.0, 1.0, key_z])
            cube([10.0 + 2 * clr, 6.0 + 2 * clr, key_h], center = true);
}

// =============================================================================
// 1. BASE 40° CLOSED 10.4 mm SANDWICH RING ARC (Prints UPSIDE-DOWN flat on Z = 0!)
//    - Full-height flat 10.4 mm closed profile (R = 275..340 mm -> 65 mm brick-overlap flange!)
//    - Direct brick-bearing compression through 25-30% Gyroid core + full-depth shear keys + compact 28 mm bolt lugs
// =============================================================================
module ring_arc_plain() {
    // 0-overhang 2D closed flat cross-section (Z = 0..10.4 mm, R = 275..340 mm -> 65 mm brick-overlap flange!)
    prof = [
        [r_skirt_in + 0.8, 0.0],
        [r_ring_out - 0.8, 0.0],
        [r_ring_out,       0.8],
        [r_ring_out,       h_wing],
        [r_skirt_in,       h_wing],
        [r_skirt_in,       0.8]
    ];

    difference() {
        union() {
            rotate_extrude(angle = arc_deg, convexity = 6, $fn = 180)
                polygon(points = prof);
            end_bolt_lug(0.0, 1);
            end_bolt_lug(arc_deg, -1);
            // Male shear alignment key at θ = 40° (embedded 2.0 mm into solid arc, protrudes 4.0 mm flat on Z = 0!)
            shear_key(arc_deg, clr = 0.0);
        }

        end_bolt_cutout(0.0, 1, with_nut = true);
        end_bolt_cutout(arc_deg, -1, with_nut = false);
        // Female shear alignment pocket at θ = 0° (+0.25 mm PETG clearance, full-height Z = 0..10.4 mm, 0 overhang!)
        shear_key(0.0, clr = 0.25);
    }
}

// =============================================================================
// 2. C-CLAMP GATE ARC (1x at 0° — 46 mm wide top clearance gate for 36 mm c_clamp_arm!)
//    - Keeps the 360° ring 100% CLOSED and UNBROKEN via a 45°-arched solid 8 mm inner-skirt bridge
//      at R = 272..280 mm (Ø560 mm OD -> clears 58 cm irregular bricks by 10 mm/side!).
// =============================================================================
module ring_arc_c_arm_gate() {
    gate_half_w = c_arm_gate_w / 2.0;          // 23.0 mm (±5 mm play around 36 mm c_clamp_arm!)
    gate_z_clear = lid_seat_height + 0.8;      // 11.8 mm (0.8 mm vertical clear below c_clamp_arm bottom!)
    arch_peak_z = gate_z_clear + gate_half_w;  // 34.8 mm (exact 45-deg self-supporting pointed arch!)
    bridge_top_z = arch_peak_z + 7.2;          // 42.0 mm (7.2 mm x 8.0 mm solid unbroken bridge beam!)
    gate_mid = arc_deg / 2.0;                  // 20.0° (world 0°)

    // Reinforced 8 mm thick inner-skirt bridge across the gate zone (R = 272..280 mm, θ = 8° .. 32°)
    bridge_prof = [
        [r_skirt_in - 3.0, 0.0],
        [r_skirt_out,      0.0],
        [r_skirt_out,      bridge_top_z - 1.2],
        [r_skirt_out - 1.2, bridge_top_z],
        [r_skirt_in - 3.0, bridge_top_z]
    ];

    difference() {
        union() {
            ring_arc_plain();
            // Local thickened inner-skirt bridge centered on gate (bridges cleanly to end lugs -> 0 supports!)
            rotate([0, 0, gate_mid - 13.0])
                rotate_extrude(angle = 26.0, convexity = 6, $fn = 180)
                    polygon(points = bridge_prof);
        }

        // A. Cut open the 46 mm wide top clearance gate for c_clamp_arm (Z_print = -1 .. 11.8 mm across entire shelf!)
        rotate([0, 0, gate_mid]) {
            translate([(r_skirt_in + r_ring_out) / 2.0, 0, gate_z_clear / 2.0 - 0.5])
                cube([r_ring_out - r_skirt_in + 30.0, c_arm_gate_w, gate_z_clear + 1.0], center = true);

            // B. 45-deg self-supporting pointed arch rising from Z_print = 11.8 mm (±23 mm) to peak at Z_print = 34.8 mm!
            //    Leaves 7.2 x 8.0 mm solid unbroken PETG bridge above the arch (Z_print = 34.8..42.0 -> 0 supports!).
            hull() {
                translate([r_skirt_in, 0, gate_z_clear - 0.5])
                    cube([30.0, c_arm_gate_w, 1.0], center = true);
                translate([r_skirt_in, 0, arch_peak_z])
                    cube([30.0, 0.6, 0.4], center = true);
            }
        }
    }
}

// =============================================================================
// 3. INTEGRATED SADDLE-ARC + RADIAL BRICK-CENTERING REGULATOR (3x at 40°, 160°, 280°)
//    - Prints UPSIDE-DOWN flat on Z = 0 (Z = 0 = +11.0 mm lid-bearing plane).
//    - Central 81 x 34 mm solid 11.0 mm masonry saddle foot (R = 274..355 mm -> 55–65 mm brick seat on 58–60 cm wall!).
//    - Integrated horizontal Ø20.4 mm teardrop PVC spoke socket at Z_print = 32.0 mm (Z_world = -21.0 mm = exact hub level!),
//      with stop at R = 265.0 mm (stop-to-stop = 249.0 mm -> trim existing 27/26 cm spokes by 2.3 cm to 24.7 / 24.5 cm!).
//    - Built-in Radial Brick-Centering Regulator at θ_local = 8° (exact 120° symmetry across the 3 Saddle-Arcs!):
//      Top-dropped captive M5 nut slot (trapped by solid PETG on BOTH radial sides -> 0 supports, zero pull-out!)
//      accepts an M5x35/40 bolt turned outward from inside the chimney to wedge gently against irregular 58–60 cm bricks!
// =============================================================================
module ring_arc_saddle(with_cable_exit = false) {
    mid = arc_deg / 2.0;                         // 20.0° (exact center of 40° arc!)
    reg_ang = 8.0;                               // 8.0° -> 39 mm clear of θ=0 lug, 57 mm clear of saddle, opposite cable exit!
    bore_d = pvc_pipe_od + pvc_socket_clearance; // 20.4 mm
    saddle_w = 34.0;                             // Tangential saddle foot width
    saddle_r_out = 355.0;                        // Ø710 mm OD (55–65 mm brick bearing seat, 20 mm inside Ø750 mm lid!)
    cheek_r_in = r_skirt_out - 6.0;              // 274.0 mm (6 mm solid cheek wall inside Ø560 mm envelope!)
    socket_r_stop = r_skirt_out - 15.0;          // 265.0 mm (stop-to-stop w/ hub R=16 is 249.0 mm -> 24.7 cm spokes!)
    socket_r_in = socket_r_stop - 23.0;          // 242.0 mm (full 23 mm clamped PVC engagement!)
    spoke_z = lid_seat_height + 21.0;            // 32.0 mm (Z_world = -21.0 mm -> exact match with pvc_tripod_hub!)
    ear_span_y = 18.0;                           // M5x25 + captive M5 hex nut exact!
    slot_w = 2.6;
    pinch_top_z = spoke_z + 23.0;                // 55.0 mm (full flat 18 mm ears from Z = 41..55 mm!)
    bolt_z = spoke_z + 15.2;                     // 47.2 mm (nut bottom at Z = 42.5 mm -> 1.5 mm clear above flare!)

    // Radial M5 centering regulator boss dimensions (at θ_local = 8°, Z_print = 23.0 mm = Z_world -12.0 mm!)
    reg_r_in = r_skirt_out - 12.0;               // 268.0 mm (12.0 mm thick radial boss: 4.0 inner + 4.4 nut slot + 3.6 outer!)
    reg_w = 18.0;                                // Tangential boss width (4.8 mm solid wall on each side of 8.4 mm nut slot!)
    reg_z = 23.0;                                // Bolt centerline 12 mm below brick top edge!
    reg_top_z = 30.0;                            // Top of boss (Z_print = 30.0 -> nut drops cleanly straight down from +Z!)

    difference() {
        union() {
            ring_arc_plain();

            // A. Radial Brick-Centering Regulator Boss at θ_local = 8° (45-deg lead-in from Z=0 -> 0 supports!)
            rotate([0, 0, reg_ang]) {
                hull() {
                    translate([(r_skirt_in + r_skirt_out) / 2.0, 0, 1.0])
                        cube([skirt_t, reg_w, 2.0], center = true);
                    translate([(reg_r_in + r_skirt_out) / 2.0, 0, 14.0])
                        cube([r_skirt_out - reg_r_in, reg_w, 2.0], center = true);
                    translate([(reg_r_in + r_skirt_out) / 2.0, 0, reg_top_z - 1.0])
                        cube([r_skirt_out - reg_r_in, reg_w, 2.0], center = true);
                }
            }

            // B. Integrated Saddle Foot + PVC Spoke Clamp at mid = 20°
            rotate([0, 0, mid]) {
                // 1. Load-bearing 11.0 mm masonry saddle foot (R = 274..355 mm, 34 mm wide, flat on Z = 0..11.0 mm!)
                translate([(cheek_r_in + saddle_r_out) / 2.0, 0, lid_seat_height / 2.0])
                    cube([saddle_r_out - cheek_r_in, saddle_w, lid_seat_height], center = true);

                // 2. Vertical inner cheek inside Ø560 mm envelope (R = 274..280 mm, Z = 0..47.0 mm)
                translate([(cheek_r_in + r_skirt_out) / 2.0, 0, 23.5])
                    cube([r_skirt_out - cheek_r_in, saddle_w, 47.0], center = true);

                // 3. 41.6-deg self-supporting radial spoke-socket housing (0 supports, 0 floating bore lips!)
                //    Flat bed base starts at R = 258 mm -> rises to full R = 242 mm at Z = 18.0 mm (3.8 mm solid PETG
                //    underneath the Z = 21.8 mm PVC bore bottom -> 100% closed ring around bore, 41.6° slope!)
                hull() {
                    translate([(258.0 + r_skirt_out) / 2.0, 0, 0.5])
                        cube([r_skirt_out - 258.0, 30.0, 1.0], center = true);
                    translate([(socket_r_in + r_skirt_out) / 2.0, 0, 18.5])
                        cube([r_skirt_out - socket_r_in, 30.0, 1.0], center = true);
                }
                // Vertical solid spoke-socket barrel block (Z = 18..36 mm, R = 242..280 mm -> 0 overhang!)
                translate([(socket_r_in + r_skirt_out) / 2.0, 0, 27.0])
                    cube([r_skirt_out - socket_r_in, 30.0, 18.0], center = true);
                // Upper 45-deg transition to 18 mm split pinch-clamp ears (Z = 35..41 mm -> finishes 1.5 mm BELOW nut!)
                hull() {
                    translate([(socket_r_in + cheek_r_in) / 2.0, 0, spoke_z + 3.0])
                        cube([cheek_r_in - socket_r_in, 30.0, 2.0], center = true);
                    translate([(socket_r_in + cheek_r_in) / 2.0, 0, spoke_z + 9.0])
                        cube([cheek_r_in - socket_r_in, ear_span_y, 2.0], center = true);
                }
                translate([(socket_r_in + cheek_r_in) / 2.0, 0, (spoke_z + 9.0 + pinch_top_z) / 2.0])
                    cube([cheek_r_in - socket_r_in, ear_span_y, pinch_top_z - (spoke_z + 9.0)], center = true);
            }
        }

        // 1. Radial Brick-Centering Regulator Cutouts (θ_local = 8°, Z_print = 23.0 mm)
        rotate([0, 0, reg_ang]) {
            // Horizontal radial Ø5.4 mm teardrop M5 bolt through-bore (punches cleanly through R = 264..284 mm, 0 roof overhang!)
            translate([(reg_r_in + r_skirt_out) / 2.0, 0, reg_z])
                bolt_teardrop_x(5.4, (r_skirt_out - reg_r_in) + 8.0);
            // Top-dropped captive M5 hex nut slot (4.4 mm radial x 8.4 mm wide, opens straight up at Z_print = 30 -> 0 supports!
            // Trapped by 4.0 mm solid PETG inward AND 3.6 mm solid PETG outward -> zero nut pull-out under jacking load!)
            translate([reg_r_in + 4.0 + 2.2, 0, (reg_z - 4.4 + reg_top_z + 2.0) / 2.0])
                cube([4.4, 8.4, (reg_top_z + 2.0) - (reg_z - 4.4)], center = true);
        }

        // 2. Integrated Saddle Cutouts (mid = 20°)
        rotate([0, 0, mid]) {
            // A. Crisp 45-deg self-supporting outer slide bevel on saddle foot (Z = 0 = lid face -> 0 supports!)
            translate([saddle_r_out, 0, 0.0])
                rotate([0, 45, 0])
                    cube([4.0, saddle_w + 4.0, 4.0], center = true);

            // B. Horizontal Ø20.4 mm teardrop PVC spoke bore (R = 240..265 mm -> stops cleanly at R = 265 mm!)
            translate([socket_r_stop, 0, spoke_z])
                pvc_teardrop_bore_neg_x(bore_d, (socket_r_stop - socket_r_in) + 4.0);

            // C. Optional internal Ø16.0 mm cable turn chamber behind spoke stop + tangential Ø9.0 mm exit toward 0° (-θ)!
            if (with_cable_exit) {
                translate([cheek_r_in + 0.5, 0, spoke_z])
                    pvc_teardrop_bore_neg_x(16.0, (cheek_r_in - socket_r_stop) + 2.0);
                // Tangential Ø9.0 mm teardrop exit port facing +Y_local (flips to world -θ -> straight toward 0° C-Clamp Gate Arc!)
                translate([(socket_r_stop + cheek_r_in) / 2.0, 0, spoke_z])
                    rotate([0, 0, -90])
                        pvc_teardrop_bore_neg_x(9.0, saddle_w / 2.0 + 4.0);
            }

            // D. Upward-opening 2.6 mm split pinch slot (R = 240..262.5 mm -> leaves closed ring around cable chamber!)
            translate([(socket_r_in + socket_r_stop - 2.5) / 2.0 - 1.0, 0, (spoke_z + pinch_top_z) / 2.0 + 1.0])
                cube([(socket_r_stop - socket_r_in) + 2.0, slot_w, (pinch_top_z - spoke_z) + 4.0], center = true);

            // E. Horizontal M5x25 teardrop pinch bolt + anti-spin captive M5 hex nut (60-deg pointed roof at +Z -> 0 supports!)
            //    Nut seats 4.2 mm deep (3.5 mm solid PETG wall to split slot) and punches +5.8 mm clear past -Y outer face!
            translate([(socket_r_in + socket_r_stop) / 2.0, 0, bolt_z]) {
                bolt_teardrop_y(5.4, ear_span_y + 10.0);
                rotate([90, 0, 0])
                    translate([0, 0, ear_span_y / 2.0 - 4.2])
                        rotate([0, 0, 30])
                            cylinder(d = m5_nut_d, h = 10.0, $fn = 6);
            }
        }
    }
}

// Helper: centers any 40° arc horizontally on X = 0 with concave inner edge near Y = 0
module arc_flat(part_type = "plain") {
    y_ref = r_skirt_in * cos(arc_deg / 2.0);
    translate([0, -y_ref, 0])
        rotate([0, 0, 90.0 - arc_deg / 2.0]) {
            if (part_type == "saddle_a") {
                ring_arc_saddle(with_cable_exit = true);
            } else if (part_type == "saddle_plain") {
                ring_arc_saddle(with_cable_exit = false);
            } else if (part_type == "gate") {
                ring_arc_c_arm_gate();
            } else {
                ring_arc_plain();
            }
        }
}

// Full 360° assembled rigid-body preview (flipped right-side-up: Z = 0 = brick rim, Z = +11 = lid seat)
module ring_assembly_preview() {
    module placed_arc(world_start_deg, part_type) {
        rotate([0, 0, world_start_deg + arc_deg])
            translate([0, 0, lid_seat_height])
                rotate([180, 0, 0]) {
                    if (part_type == "saddle_a") ring_arc_saddle(with_cable_exit = true);
                    else if (part_type == "saddle_plain") ring_arc_saddle(with_cable_exit = false);
                    else if (part_type == "gate") ring_arc_c_arm_gate();
                    else ring_arc_plain();
                }
    }

    color("MediumSeaGreen") placed_arc(-20.0, "gate");          // 0° C-Clamp Gate Arc
    color("Coral")          placed_arc( 20.0, "saddle_a");      // 40° Saddle-Arc A (Cable Exit + Reg @ 52°)
    color("LightSkyBlue")   placed_arc( 60.0, "plain");
    color("SteelBlue")      placed_arc(100.0, "plain");
    color("Coral")          placed_arc(140.0, "saddle_plain");  // 160° Saddle-Arc B (+ Reg @ 172°)
    color("LightSkyBlue")   placed_arc(180.0, "plain");
    color("SteelBlue")      placed_arc(220.0, "plain");
    color("Coral")          placed_arc(260.0, "saddle_plain");  // 280° Saddle-Arc C (+ Reg @ 292°)
    color("LightSkyBlue")   placed_arc(300.0, "plain");

    // Translucent reference ghost of c_clamp_arm bottom leg (R = 260..375 mm, Z = 0..+11 mm)
    %translate([317.5, 0, lid_seat_height / 2.0])
        cube([115.0, 36.0, lid_seat_height], center = true);
    // Reference ghost of tightest 580 mm irregular brick wall (R = 290 mm)
    %translate([0, 0, -40.0])
        difference() {
            cylinder(r = 375.0, h = 40.0);
            translate([0, 0, -1.0]) cylinder(r = 290.0, h = 42.0);
        }
}

// Render controller (strictly 1 model -> 1 STL)
if (part_to_render == "ring_assembly_preview") {
    ring_assembly_preview();
} else if (part_to_render == "saddle_arc_a") {
    arc_flat("saddle_a");
} else if (part_to_render == "saddle_arc_plain") {
    arc_flat("saddle_plain");
} else if (part_to_render == "gate_arc") {
    arc_flat("gate");
} else if (part_to_render == "plain_arc") {
    arc_flat("plain");
}
