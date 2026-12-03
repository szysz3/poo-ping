/*
 * PooPing v4 — Monolithic Bolted 360° Rim Ring with Integrated PVC Tripod Saddles
 *
 * Replaces the 12 loose dovetail draft-ring pieces + 3 standalone saddles + 6 zip-ties of case_v3.scad
 * with ONE unified, rigid, drop-proof Ø658 mm bolted wheel assembled from 9x 40° PETG arcs:
 *   - 1x C-Clamp Gate Arc (0°)    : 46 mm wide top clearance gate for c_clamp_arm's 36 mm bottom leg
 *                                   (so the 57 kg concrete lid + c_clamp_arm slide freely with ZERO conflict!),
 *                                   bridged underneath by an unbroken 45°-arched inner skirt beam so the
 *                                   360° bolted ring is NEVER split open.
 *   - 3x Saddle-Arcs (40°, 160°, 280°, exact 120° tripod symmetry):
 *                                   11.0 mm load-bearing masonry saddle feet + integrated Ø20.4 mm PVC spoke
 *                                   pinch clamps molded monolithically into the ring arcs!
 *                                   (Saddle-Arc A at 40° includes the tangential cable exit facing 0°.)
 *                                   Reuses your EXISTING cut PVC spokes (2x 27.0 cm + 1x 26.0 cm) and
 *                                   matches pvc_tripod_hub's exact Z = -21.0 mm spoke centerline!
 *   - 5x Plain Ring Arcs          : 10.4 mm brick-side relief (0.6 mm clear of uneven mortar bumps while
 *                                   presenting ONE mirror-flat Z = +11.0 mm lid-facing glide plane!).
 *
 * Mechanical Assembly (100% Drop-Proof, 0 Zip-Ties, 0 Supports on Bambu Lab A1):
 *   - Every 40° joint bolts circumferentially via radial inner-skirt flange lugs + alignment shear key
 *     using 9x M5x16 stainless bolts + 9x captive M5 hex nuts (zero protruding hardware on top or bottom!).
 *   - Once bolted together on the lawn with your 3 PVC spokes, pvc_tripod_hub, 84 cm drop pipe,
 *     XPS disc + flange, and sensor head, the ENTIRE rig behaves as ONE single rigid
 *     Ø658 mm lift-out unit that physically cannot fit down the Ø610 mm chimney.
 *
 * Extra Hardware Required:
 *   - 9x M5x16 mm stainless bolts + 9x M5 hex nuts (circumferential ring joints)
 *   - Reuses the existing 3x M5x25 bolts + 3x M5 hex nuts from the 3 old rim saddles for the PVC spoke clamps.
 *
 * Bambu Lab A1 Slicer Settings (0 supports, 256 x 256 mm bed):
 *   White/grey PETG, Split -> To Objects, 0.20 mm layers, 4-5 walls, 5 top/bottom, 25% Gyroid, 5 mm outer brim.
 */

/* [Render Selection] */
part_to_render = "ring_plate1_saddles_ab"; // [ring_plate1_saddles_ab:Plate 1 - Saddle-Arc A (Cable) + Saddle-Arc B, ring_plate2_saddle_c_gate:Plate 2 - Saddle-Arc C + C-Clamp Gate Arc + Plain Arc, ring_plate3_plain_4x:Plate 3 - 4x Plain Ring Arcs, ring_assembly_preview:Full 360° Assembled Ring Preview, saddle_arc_a:Single Saddle-Arc A (Cable Exit), saddle_arc_plain:Single Saddle-Arc B/C (Plain), gate_arc:Single C-Clamp Gate Arc (0°), plain_arc:Single Plain 40° Ring Arc]

/* [Concrete Lid, Chimney & PVC Tripod Calibration (Shared with case_v3.scad)] */
lid_diameter = 750.0;
chimney_inner_d = 610.0;
// Uniform 11.0 mm brick-to-lid seat height (exact match with c_clamp_arm!)
lid_seat_height = 11.0;
// 0.6 mm masonry-bump relief under non-saddle ring wings (all tops stay dead-flat at +11.0 mm!)
ring_brick_relief = 0.6;
// Radial clearance inside rough Ø610 mm concrete wall (skirt outer face at R = 303.0 mm)
ring_wall_clr = 2.0;
// Brick-shelf bearing width for plain ring arcs (24 mm -> R_out = 329 mm -> Ø658 mm wheel)
ring_shelf_w = 24.0;
// Vertical inner drop skirt depth below brick rim (22 mm; clears Z = -90 mm XPS disc by >50 mm!)
ring_skirt_h = 22.0;
// Clear tangential gate width for 36 mm c_clamp_arm bottom leg (+-5 mm alignment play!)
c_arm_gate_w = 46.0;
// Rigid PVC-U conduit (AKS Zielonka RLM 20 = 20.0 mm OD)
pvc_pipe_od = 20.0;
pvc_socket_clearance = 0.4;

/* [Hidden] */
$fn = 72;
m5_nut_d = 9.4;

arc_deg = 40.0;                                 // 9 x 40° = 360° exact!
r_in = chimney_inner_d / 2.0;                   // 305.0 mm
r_skirt_out = r_in - ring_wall_clr;             // 303.0 mm
skirt_t = 5.0;
r_skirt_in = r_skirt_out - skirt_t;             // 298.0 mm
r_ring_out = r_in + ring_shelf_w;               // 329.0 mm (Ø658 mm OD)
h_wing = lid_seat_height - ring_brick_relief;   // 10.4 mm (brick-side 0.6 mm relief)
h_total_skirt = lid_seat_height + ring_skirt_h; // 33.0 mm printed height (Z = 0..33 mm)

// Circumferential M5x16 bolt flange lug dimensions (projects inward on inner skirt -> 0 supports!)
lug_r_in = r_skirt_in - 15.0;                   // 283.0 mm (15 mm radial depth)
lug_t = 7.0;                                    // 7.0 + 7.0 = 14.0 mm mated thickness -> M5x16 + recessed nut exact!
lug_bolt_r = r_skirt_in - 8.0;                  // 290.0 mm
lug_bolt_z = 23.0;                              // Z_world = -12.0 mm (cleanly below brick rim)

// Support-free horizontal teardrop bore along radial -X (pointing inward from chimney wall toward center)
module pvc_teardrop_bore_neg_x(bore_d, length) {
    r = bore_d / 2.0;
    hull() {
        rotate([0, -90, 0])
            cylinder(r = r, h = length);
        translate([-length / 2.0, 0, r * 1.414])
            cube([length, 0.6, 0.2], center = true);
    }
}

// Radial bolted end-flange lug placed at angle `ang` (facing_sign = +1 at θ=0 facing +θ, -1 at θ=40 facing -θ)
module end_bolt_lug(ang, facing_sign) {
    rotate([0, 0, ang])
        translate([0, facing_sign * (lug_t / 2.0), 0]) {
            // 45-deg self-supporting lead-in from flat Z = 0 rim up to full 15 mm radial lug (Z = 10..33 mm -> 0 supports!)
            hull() {
                translate([r_skirt_in + 1.0, 0, 1.0])
                    cube([2.0, lug_t, 2.0], center = true);
                translate([(lug_r_in + r_skirt_in) / 2.0 + 1.0, 0, 15.0])
                    cube([r_skirt_in - lug_r_in + 2.0, lug_t, 2.0], center = true);
                translate([(lug_r_in + r_skirt_in) / 2.0 + 1.0, 0, h_total_skirt - 1.0])
                    cube([r_skirt_in - lug_r_in + 2.0, lug_t, 2.0], center = true);
            }
        }
}

// Bolt hole + optional captive M5 hex nut pocket at end flange (`with_nut=true` on θ=0 end)
module end_bolt_cutout(ang, facing_sign, with_nut = false) {
    rotate([0, 0, ang])
        translate([lug_bolt_r, facing_sign * (lug_t / 2.0), lug_bolt_z])
            rotate([90, 0, 0]) {
                cylinder(d = 5.4, h = lug_t + 6.0, center = true);
                if (with_nut) {
                    // Captive M5 hex nut recessed 2.5 mm on inner face of θ=0 lug (60-deg roof at +Z -> 0 supports!)
                    translate([0, 0, -facing_sign * (lug_t / 2.0 - 2.2)])
                        rotate([0, 0, 30])
                            cylinder(d = m5_nut_d, h = 4.6, center = true, $fn = 6);
                }
            }
}

// Flat-on-bed shear registration key at Z = 0..5.2 mm (0 overhang, 0 supports! Root embedded 2.0 mm into θ=40° end!)
module shear_key(ang, clr = 0.0) {
    rotate([0, 0, ang])
        translate([r_in + ring_shelf_w / 2.0, 1.0, (5.2 + clr) / 2.0 - (clr > 0 ? 0.5 : 0.0)])
            cube([8.0 + 2 * clr, 6.0 + 2 * clr, 5.2 + (clr > 0 ? clr + 1.0 : 0.0)], center = true);
}

// =============================================================================
// 1. BASE 40° RING ARC (Prints UPSIDE-DOWN flat on Z = 0 = mirror-flat +11.0 mm lid glide face!)
// =============================================================================
module ring_arc_plain() {
    // 0-overhang 2D cross-section: Z = 0..10.4 mm brick-shelf wing (0.6 mm relief above rough bricks!)
    // + Z = 0..33.0 mm vertical inner drop skirt (R = 298..303 mm)
    prof = [
        [r_skirt_in + 0.8, 0.0],
        [r_ring_out - 0.8, 0.0],
        [r_ring_out,       0.8],
        [r_ring_out,       h_wing],
        [r_skirt_out + 2.5, h_wing],
        [r_skirt_out,       h_wing + 2.5],
        [r_skirt_out,       h_total_skirt - 1.2],
        [r_skirt_out - 1.2, h_total_skirt],
        [r_skirt_in,        h_total_skirt],
        [r_skirt_in,        0.8]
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
        // Female shear alignment pocket at θ = 0° (+0.25 mm PETG clearance, opens at Z = 0..5.45 mm)
        shear_key(0.0, clr = 0.25);
    }
}

// =============================================================================
// 2. C-CLAMP GATE ARC (1x at 0° — 46 mm wide top clearance gate for 36 mm c_clamp_arm!)
//    - Keeps the 360° ring 100% CLOSED and UNBROKEN via a 45°-arched solid 8 mm inner-skirt bridge
//      below Z_world = -0.8 mm (Z_print = 11.8 .. 42.0 mm -> 0 supports, 0 bridging, 0 collision!).
// =============================================================================
module ring_arc_c_arm_gate() {
    gate_half_w = c_arm_gate_w / 2.0;          // 23.0 mm (±5 mm play around 36 mm c_clamp_arm!)
    gate_z_clear = lid_seat_height + 0.8;      // 11.8 mm (0.8 mm vertical clear below c_clamp_arm bottom!)
    arch_peak_z = gate_z_clear + gate_half_w;  // 34.8 mm (exact 45-deg self-supporting pointed arch!)
    bridge_top_z = arch_peak_z + 7.2;          // 42.0 mm (7.2 mm x 8.0 mm solid unbroken bridge beam!)
    gate_mid = arc_deg / 2.0;                  // 20.0° (world 0°)

    // Reinforced 8 mm thick inner-skirt bridge across the gate zone (θ = 10° .. 30°)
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
            // Local thickened inner-skirt bridge centered on gate (tapers smoothly at 45° from Z = 0..42)
            rotate([0, 0, gate_mid - 11.0])
                rotate_extrude(angle = 22.0, convexity = 6, $fn = 180)
                    polygon(points = bridge_prof);
        }

        // A. Cut open the 46 mm wide top clearance gate for c_clamp_arm (Z_print = -1 .. 11.8 mm across entire shelf!)
        rotate([0, 0, gate_mid]) {
            translate([r_in + 10.0, 0, gate_z_clear / 2.0 - 0.5])
                cube([110.0, c_arm_gate_w, gate_z_clear + 1.0], center = true);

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
// 3. INTEGRATED SADDLE-ARC (3x at 40°, 160°, 280° — exact 120° PVC tripod symmetry!)
//    - Prints UPSIDE-DOWN flat on Z = 0 (Z = 0 = +11.0 mm lid-bearing plane).
//    - Central 60 x 34 mm saddle foot extends to Z_print = 11.0 mm (touches brick rim at exact 11.0 mm!).
//    - Integrated horizontal Ø20.4 mm teardrop PVC spoke socket at Z_print = 32.0 mm (Z_world = -21.0 mm =
//      exact 0.00 mm level match with pvc_tripod_hub!), with stop at R = 288 mm (reuses existing 27/26 cm spokes!).
//    - Optional tangential Ø9.0 mm cable exit port on Saddle-Arc A facing -θ toward the 0° C-Clamp Gate Arc!
// =============================================================================
module ring_arc_saddle(with_cable_exit = false) {
    mid = arc_deg / 2.0;                         // 20.0° (exact center of 40° arc!)
    bore_d = pvc_pipe_od + pvc_socket_clearance; // 20.4 mm
    saddle_w = 34.0;                             // Tangential saddle foot width
    saddle_r_out = r_in + 60.0;                  // 365.0 mm (60 mm masonry pad, 10 mm inside Ø750 mm lid!)
    cheek_r_in = r_in - 8.0;                     // 297.0 mm (8 mm vertical cheek wall)
    socket_r_stop = r_in - 17.0;                 // 288.0 mm (exact match with case_v3 socket_stop_y = 17.0 mm!)
    socket_r_in = r_in - 40.0;                   // 265.0 mm (23 mm clamped PVC engagement -> existing 27/26 cm spokes!)
    spoke_z = lid_seat_height + 21.0;            // 32.0 mm (Z_world = -21.0 mm -> exact match with pvc_tripod_hub!)
    ear_span_y = 18.0;                           // M5x25 + captive M5 hex nut exact!
    slot_w = 2.6;
    pinch_top_z = spoke_z + 20.0;                // 52.0 mm (20 mm ears above spoke center -> M5x25 at Z = 45.8!)
    bolt_z = spoke_z + 13.8;                     // 45.8 mm

    difference() {
        union() {
            ring_arc_plain();

            rotate([0, 0, mid]) {
                // 1. Load-bearing 11.0 mm masonry saddle foot (R = 297..365 mm, 34 mm wide, flat on Z = 0..11.0 mm!)
                translate([(cheek_r_in + saddle_r_out) / 2.0, 0, lid_seat_height / 2.0])
                    cube([saddle_r_out - cheek_r_in, saddle_w, lid_seat_height], center = true);

                // 2. Vertical inner cheek hugging chimney wall (R = 297..303 mm, Z = 0..47.0 mm)
                translate([(cheek_r_in + r_skirt_out) / 2.0, 0, 23.5])
                    cube([r_skirt_out - cheek_r_in, saddle_w, 47.0], center = true);

                // 3. 45-deg self-supporting radial spoke-socket housing (flares smoothly inward from Z=0..32 -> 0 supports!)
                hull() {
                    translate([(cheek_r_in + r_skirt_out) / 2.0, 0, 1.0])
                        cube([r_skirt_out - cheek_r_in, 30.0, 2.0], center = true);
                    translate([(socket_r_in + cheek_r_in) / 2.0, 0, spoke_z])
                        cube([cheek_r_in - socket_r_in, 30.0, 14.0], center = true);
                }
                // Upper transition to 18 mm split pinch-clamp ears (Z = 39..52 mm -> 0 overhangs!)
                hull() {
                    translate([(socket_r_in + cheek_r_in) / 2.0, 0, spoke_z + 7.0])
                        cube([cheek_r_in - socket_r_in, 30.0, 2.0], center = true);
                    translate([(socket_r_in + cheek_r_in) / 2.0, 0, spoke_z + 11.0])
                        cube([cheek_r_in - socket_r_in, ear_span_y, 2.0], center = true);
                }
                translate([(socket_r_in + cheek_r_in) / 2.0, 0, (spoke_z + 11.0 + pinch_top_z) / 2.0])
                    cube([cheek_r_in - socket_r_in, ear_span_y, pinch_top_z - (spoke_z + 11.0)], center = true);
            }
        }

        rotate([0, 0, mid]) {
            // A. Smooth 30-deg outer slide bevel on saddle foot (Z = 0 = lid face) so 57 kg lid glides cleanly!
            translate([saddle_r_out, 0, 0.0])
                rotate([0, 30, 0])
                    cube([10.0, saddle_w + 4.0, 6.0], center = true);

            // B. Horizontal Ø20.4 mm teardrop PVC spoke bore (R = 263..288 mm -> stops cleanly at R = 288 mm!)
            translate([socket_r_stop, 0, spoke_z])
                pvc_teardrop_bore_neg_x(bore_d, (socket_r_stop - socket_r_in) + 4.0);

            // C. Optional internal Ø16.0 mm cable turn chamber behind spoke stop + tangential Ø9.0 mm exit toward 0° (-Y)!
            if (with_cable_exit) {
                translate([cheek_r_in + 0.5, 0, spoke_z])
                    pvc_teardrop_bore_neg_x(16.0, (cheek_r_in - socket_r_stop) + 2.0);
                // Tangential Ø9.0 mm teardrop exit port facing +Y_local (flips to world -θ -> straight toward 0° C-Clamp Gate Arc!)
                translate([r_in - 12.5, 0, spoke_z])
                    rotate([0, 0, -90])
                        pvc_teardrop_bore_neg_x(9.0, saddle_w / 2.0 + 4.0);
            }

            // D. Upward-opening 2.6 mm split pinch slot (R = 263..285.5 mm -> leaves closed ring around cable chamber!)
            translate([(socket_r_in + socket_r_stop - 2.5) / 2.0 - 1.0, 0, spoke_z + 11.5])
                cube([(socket_r_stop - socket_r_in) + 2.0, slot_w, 25.0], center = true);

            // E. Horizontal M5x25 pinch bolt + anti-spin captive M5 hex nut (60-deg pointed roof at +Z -> 0 supports!)
            translate([r_in - 29.0, 0, bolt_z])
                rotate([90, 0, 0]) {
                    cylinder(d = 5.4, h = ear_span_y + 4.0, center = true);
                    translate([0, 0, ear_span_y / 2.0 - 2.4])
                        rotate([0, 0, 30])
                            cylinder(d = m5_nut_d, h = 4.6, center = true, $fn = 6);
                }
        }
    }
}

// Helper: centers any 40° arc horizontally on X = 0 with concave inner skirt near Y = 0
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

// =============================================================================
// 3 PRODUCTION PRINT PLATES (Bambu Lab A1: 256 x 256 mm, >= 12 mm gaps, 0 supports!)
//   Total: 1x Saddle-Arc A + 2x Saddle-Arc B/C + 1x C-Clamp Gate Arc + 5x Plain Arcs = 9x 40° = 360°
// =============================================================================
module ring_plate1_saddles_ab() {
    // 2x Saddle-Arcs nested cleanly (bbox: ~225 x 220 mm, 20 mm gap!)
    translate([0, -73.0, 0]) arc_flat("saddle_a");
    translate([0,  47.0, 0]) arc_flat("saddle_plain");
}

module ring_plate2_saddle_c_gate() {
    // 1x Saddle-Arc C + 1x C-Clamp Gate Arc + 1x Plain Arc (bbox: ~225 x 238 mm)
    translate([0, -96.0, 0]) arc_flat("saddle_plain");
    translate([0,   6.0, 0]) arc_flat("gate");
    translate([0,  70.0, 0]) arc_flat("plain");
}

module ring_plate3_plain_4x() {
    // Remaining 4x Plain 40° Arcs nested cleanly (bbox: ~225 x 235 mm)
    translate([0, -104.0, 0]) arc_flat("plain");
    translate([0,  -44.0, 0]) arc_flat("plain");
    translate([0,   16.0, 0]) arc_flat("plain");
    translate([0,   76.0, 0]) arc_flat("plain");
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
    color("Coral")          placed_arc( 20.0, "saddle_a");      // 40° Saddle-Arc A (Cable Exit)
    color("LightSkyBlue")   placed_arc( 60.0, "plain");
    color("SteelBlue")      placed_arc(100.0, "plain");
    color("Coral")          placed_arc(140.0, "saddle_plain");  // 160° Saddle-Arc B
    color("LightSkyBlue")   placed_arc(180.0, "plain");
    color("SteelBlue")      placed_arc(220.0, "plain");
    color("Coral")          placed_arc(260.0, "saddle_plain");  // 280° Saddle-Arc C
    color("LightSkyBlue")   placed_arc(300.0, "plain");

    // Translucent reference ghost of c_clamp_arm bottom leg sliding cleanly through 0° gate (Z = 0..+11 mm)
    %translate([r_in + 12.5, 0, lid_seat_height / 2.0])
        cube([115.0, 36.0, lid_seat_height], center = true);
}

// Render controller
if (part_to_render == "ring_plate1_saddles_ab") {
    ring_plate1_saddles_ab();
} else if (part_to_render == "ring_plate2_saddle_c_gate") {
    ring_plate2_saddle_c_gate();
} else if (part_to_render == "ring_plate3_plain_4x") {
    ring_plate3_plain_4x();
} else if (part_to_render == "ring_assembly_preview") {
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
