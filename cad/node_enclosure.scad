/*
 * PooPing — Outdoor Sensor Node Enclosure, Solar Canopy, Monolithic C-Clamp & PVC Tripod
 *
 * Support-free PETG parts (strictly 1 model -> 1 STL via ./export_stl.sh):
 *   - enclosure : Waterproof outdoor electronics & Li-Po housing (2x M3 diagonal PCB mount, 4x M3 lid inserts)
 *   - lid       : O-ring / TPU-gasketed lid with drip skirt & snap-catch rim for solar_shield
 *   - shield    : Tool-less snap-on ventilated solar canopy & M12 cable-gland porch
 *   - c_arm     : Monolithic over-the-edge concrete-lid C-clamp with isolated side snap-in Cat5e conduit
 *   - pvc_hub   : 120-deg 3-spoke horizontal + vertical Ø20 mm PVC tripod hub
 *   - pvc_head  : 4.0-deg tilted bottom ultrasonic sensor head with printed M12x1.5 hermetic bottom gland thread
 *   - gasket    : Optional printable TPU lid gasket (if not using 2.4 mm O-ring cord)
 *
 * Companion CAD modules:
 *   - cad/rim_ring.scad              : 9-segment bolted 360-deg chimney rim ring, 0-deg gate & integrated saddles
 *   - cad/sensor_cup_and_baffle.scad : Anti-capillary proud-horn SEN0311 cup & Ø96 mm XPS thermal baffle flange
 *   - cad/gateway_case.scad          : Snap-fit Heltec WiFi LoRa 32 V3 USB-C indoor gateway enclosure
 */

/* [Render Selection] */
part_to_render = "enclosure"; // [enclosure:Main Enclosure, lid:Waterproof Lid, shield:Snap-On Solar Canopy, c_arm:Concrete-Lid 5mm-UTP C-Clamp Arm, pvc_hub:120-Deg PVC Tripod Hub, pvc_head:PVC Bottom 4-Deg Sensor Head (M12 Gland), gasket:Optional Printable TPU Gasket]

/* [Concrete Septic Lid & PVC Tripod Calibration] */
// Caliper-measured concrete septic lid thickness (54.1 mm)
lid_thickness = 54.1; // [35:0.1:80]
// Uniform brick-to-lid seat height shared by c_clamp_arm and cad/rim_ring.scad integrated saddles
lid_seat_height = 11.0; // [10.0:0.5:15.0]
// Root jaw clearance for C-clamp arm at concrete rim (0.0 = exact 54.1mm match; inner top taper adds active spring friction grip!)
lid_jaw_clearance = 0.0;
// Rigid PVC-U electrical conduit outer diameter (standard Ø20.0 mm OD / 17.6 mm ID)
pvc_pipe_od = 20.0; // [16.0:0.1:26.0]
// Snug slip-fit socket bore before M5 split pinch clamp tightens (20.0 + 0.4 = 20.4 mm)
pvc_socket_clearance = 0.4;

/* [Enclosure Dimensions] */
inner_l = 112.0; // [60:1:200]
inner_w = 72.0;  // [40:1:160]
inner_h = 52.0;  // [30:1:150]
wall = 5.0;      // [3.2:0.2:8.0]
bottom_t = 4.5;  // [3.0:0.5:8.0]
lid_t = 5.0;     // [3.5:0.5:8.0]
inner_r = 3.0;   // [1.5:0.5:10.0]

/* [PCB & Hardware Mounts] */
// DFR-15088 (78x58mm ProtoBoard) mounting hole center-to-center spacing
// (Caliper-measured on DFR-15088: 76.7mm outer span - 3.5mm hole = 73.2mm; 56.4mm - 3.5mm = 52.9mm)
pcb_l = 78.0;
pcb_w = 58.0;
pcb_hole_dx = 73.2;
pcb_hole_dy = 52.9;
pcb_z = 18.0;
pcb_offset_x = -4.0; // Shifts ProtoBoard slightly away from +X M12 cable gland nut

// M3 heat-set insert hole (M3x4/M3x5: 4x enclosure lid corners + 2x diagonal ProtoBoard corbels)
insert_d = 4.1;
insert_depth = 6.5;
// true = 2x M3 heat-set inserts (M3x4/M3x5) on diagonal PCB corbels; false = Ø2.75mm direct M3 self-tapping pilot holes
pcb_mount_use_inserts = true;

// IP68 M12x1.5 cable gland (3-6.5 mm)
m12_d = 12.4;
m12_wall_t = 3.5;

// Set true only if upgrading from internal 82mm wire antenna to external SMA bulkhead (ANT0004)
include_sma_hole = false;
sma_d = 6.5;
sma_wall_t = 2.2;

/* [Waterproofing & Solar Chimney Canopy] */
oring_d = 2.4;
lip_clearance = 0.50;
lid_rib_h = 4.0;
shield_t = 3.2;
shield_air_gap = 8.0;
shield_overhang = 8.0;
// Extended +X porch completely encloses the M12 cable gland AND the Top-Arm cable exit slot (eliminates separate M12 boot!)
shield_gland_overhang = 40.0;
// Drops 60.0mm below lid top -> stops 1.5mm above C-Arm Top Leg, enclosing 100% of M12 gland & cable loop!
shield_side_drop = 60.0;

/* [PVC Bottom Sensor Head Calibration (Mates with cad/sensor_cup_and_baffle.scad)] */
plate_l = 126.0;
plate_w = 42.0;
standoff_pitch = 110.0;     // 2x M5 sensor clamping bolt pitch (matches sensor_cup_and_baffle.scad)
sensor_tilt_deg = 4.0;      // Built-in condensation-shedding tilt (droplets roll away from cable boot)

/* [Hidden] */
$fn = 64;
outer_l = inner_l + 2 * wall;        // 122.0
outer_w = inner_w + 2 * wall;        // 82.0
outer_h = inner_h + bottom_t;        // 56.5
outer_r = inner_r + wall;            // 8.0
boss_d = 11.0;
boss_offset = 4.0;
m5_nut_d = 9.4;                      // DIN 934 M5 hex nut across corners (+0.2mm clearance)

// Inline keyhole box mounting coordinates (box local X; box +X faces concrete edge / M12 gland)
// Installed on c_clamp_arm Top Leg with box center at Y_lid = 139.0 mm (Y_lid = 139.0 - X_box):
//   - Screw #1 (gland end) locked at X_box = +68.0 -> Y_lid = 71.0 mm
//   - Screw #2 (lid-center end) locked at X_box = -78.0 -> Y_lid = 217.0 mm
//   - Drop-in shifted +8.0 mm toward lid center (Y_box = 147.0), then slide -8.0 mm toward lid edge to lock!
keyhole_x_gland = 68.0;
keyhole_x_far = -78.0;
keyhole_slide = 8.0;
box_center_y_lid = 139.0;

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

// Chamfered-bottom rounded box for clean bed adhesion and impact strength
module rbox_chamfer_bottom(l, w, h, r, ch) {
    safe_r = max(1.0, min(r, min(l, w) / 2 - 0.1));
    safe_ch = min(ch, safe_r - 0.5);
    hull() {
        for (x = [-l/2 + safe_r, l/2 - safe_r])
            for (y = [-w/2 + safe_r, w/2 - safe_r]) {
                translate([x, y, 0])
                    cylinder(r1 = safe_r - safe_ch, r2 = safe_r, h = safe_ch);
                translate([x, y, safe_ch])
                    cylinder(r = safe_r, h = max(0.1, h - safe_ch));
            }
    }
}

// =============================================================================
// 1. MAIN ENCLOSURE (Sleek ear-less walls, 2x M3 diagonal PCB mount, antenna clips)
// =============================================================================
module main_enclosure() {
    oring_center_l = inner_l + wall;
    oring_center_w = inner_w + wall;
    oring_center_r = inner_r + wall / 2;
    pilaster_h = inner_h - lid_rib_h - 2.0;

    difference() {
        union() {
            // 1. Heavy-duty waterproof outer shell
            difference() {
                rbox_chamfer_bottom(outer_l, outer_w, outer_h, outer_r, 1.5);
                translate([0, 0, bottom_t])
                    rbox(inner_l, inner_w, inner_h + 1.0, inner_r);
            }

            // 2. Corner lid-mounting posts (4x M3 heat-set inserts)
            intersection() {
                translate([0, 0, bottom_t])
                    rbox(inner_l + 2.0, inner_w + 2.0, inner_h, inner_r + 1.0);
                union() {
                    for (x = [-inner_l/2 + boss_offset, inner_l/2 - boss_offset])
                        for (y = [-inner_w/2 + boss_offset, inner_w/2 - boss_offset])
                            translate([x, y, bottom_t]) {
                                cylinder(d = boss_d, h = inner_h);
                                cylinder(d1 = boss_d + 4.0, d2 = boss_d, h = 8.0);
                            }
                }
            }

            // 3. Side-wall crush-stiffening pilasters
            for (y_sign = [-1, 1]) {
                hull() {
                    translate([pcb_offset_x, y_sign * (inner_w/2 - 1.2), bottom_t + (pilaster_h - 3.0)/2])
                        cube([5.0, 2.8, pilaster_h - 3.0], center = true);
                    translate([pcb_offset_x, y_sign * (inner_w/2 - 0.1), bottom_t + pilaster_h/2])
                        cube([5.0, 0.2, pilaster_h], center = true);
                }
            }

            // 4. DFR-15088 ProtoBoard Support Corbels (2x diagonal M3 screw bosses + 2x flat support shelves)
            //    - 4x 45-deg self-supporting wall corbels leave floor bay open for Akyga AKY0156 (87.5x51x5.2mm) Li-Po + foam
            //    - Diagonal pair (-1,-1) & (+1,+1): reinforced Ø9.0x7.6mm bosses for M3x6/M3x8 screws (heat-set or self-tapping)
            //    - Opposite pair (-1,+1) & (+1,-1): clean flat support pads (no unbendable clips; 100% clear of +Y Wago overhang!)
            for (ix = [-1, 1])
                for (iy = [-1, 1]) {
                    boss_x = ix * (pcb_hole_dx / 2) + pcb_offset_x;
                    boss_y = iy * (pcb_hole_dy / 2);
                    wall_y = iy * (inner_w / 2 - 2.2);
                    is_screw_boss = (ix * iy > 0);
                    boss_h = is_screw_boss ? 7.6 : 6.0;
                    anchor_z = is_screw_boss ? 1.9 : 3.5;

                    // Lower wall anchor strip (outside 60mm battery bay; embeds 0.6mm into +-Y wall)
                    translate([boss_x, wall_y, bottom_t + anchor_z / 2])
                        cube([9.0, 5.6, anchor_z], center = true);

                    // 45-deg self-supporting corbel shelf up to Z = bottom_t + pcb_z
                    hull() {
                        translate([boss_x, wall_y, bottom_t + anchor_z])
                            cube([9.0, 5.6, 0.1], center = true);
                        translate([boss_x, boss_y, bottom_t + pcb_z - boss_h])
                            cylinder(d = 9.0, h = boss_h);
                        translate([boss_x, wall_y, bottom_t + pcb_z - boss_h / 2])
                            cube([9.0, 5.6, boss_h], center = true);
                    }
                }

            // 5. Unobstructed floor retention frame for Akyga AKY0156 (87.5 x 51 x 5.2 mm) battery + foam
            translate([pcb_offset_x, 0, bottom_t + 2.25])
                difference() {
                    cube([96.0, 60.0, 4.5], center = true);
                    cube([92.0, 56.0, 6.0], center = true);
                }

            // 6. Built-in Internal 82mm Wire Antenna Clips along upper -Y inner wall (Z = bottom_t + 38mm, >30mm from Li-Po!)
            for (ax = [-32.0, 14.0]) {
                // Support-free 45-deg shelf + upward-open C-hook holding a ~1.5-2.0mm insulated wire straight
                hull() {
                    translate([ax, -inner_w/2 + 0.1, bottom_t + 33.5])
                        cube([6.0, 0.2, 1.0], center = true);
                    translate([ax, -inner_w/2 + 2.4, bottom_t + 37.5])
                        cube([6.0, 4.8, 2.0], center = true);
                }
                // Inner wire retaining lip (leaves 2.4mm trough against -Y wall)
                translate([ax, -inner_w/2 + 3.9, bottom_t + 39.8])
                    cube([6.0, 1.8, 3.2], center = true);
            }

            // 7. Two Compact Inline +-X Keyhole Mounting Tabs (aligned with 36mm C-Arm Top Leg; 100% waterproof outside box!)
            //    - +X (gland end) tab: locked screw at X = +68, drop-in entry at X = +76 (tab tip X = +85)
            //    - -X (far end) tab  : drop-in entry at X = -70, locked screw at X = -78 (tab tip X = -87)
            hull() {
                translate([outer_l/2 - 2.0, 0, 2.9])
                    cube([4.0, 22.0, 5.8], center = true);
                translate([keyhole_x_gland + keyhole_slide, 0, 0])
                    cylinder(d = 18.0, h = 5.8);
            }
            hull() {
                translate([-outer_l/2 + 2.0, 0, 2.9])
                    cube([4.0, 22.0, 5.8], center = true);
                translate([keyhole_x_far, 0, 0])
                    cylinder(d = 18.0, h = 5.8);
            }
            // Side stiffening gussets tying both inline tabs into +-X walls (Z = 0..13mm, clear of M12 gland at Z=34.5)
            for (y_g = [-9.2, 9.2]) {
                hull() {
                    translate([outer_l/2 - 1.0, y_g, 6.5])
                        cube([2.0, 3.2, 13.0], center = true);
                    translate([keyhole_x_gland + keyhole_slide - 4.0, y_g, 2.9])
                        cube([16.0, 3.2, 5.8], center = true);
                }
                hull() {
                    translate([-outer_l/2 + 1.0, y_g, 6.5])
                        cube([2.0, 3.2, 13.0], center = true);
                    translate([keyhole_x_far + 4.0, y_g, 2.9])
                        cube([16.0, 3.2, 5.8], center = true);
                }
            }
        }

        // A. Inline Keyhole Slots + 0.8mm Locking Detent Pockets (drop in, slide 8mm toward lid edge to lock!)
        for (pair = [[keyhole_x_gland, keyhole_x_gland + keyhole_slide], [keyhole_x_far, keyhole_x_far + keyhole_slide]]) {
            x_lock = pair[0];
            x_entry = pair[1];
            // Wide entry hole (passes M5 pan head <= 10.0mm)
            translate([x_entry, 0, -1.0])
                cylinder(d = 10.4, h = 8.0);
            // Narrow 5.4mm M5 shaft slot
            hull() {
                translate([x_entry, 0, -1.0])
                    cylinder(d = 5.4, h = 8.0);
                translate([x_lock, 0, -1.0])
                    cylinder(d = 5.4, h = 8.0);
            }
            // Screw-head slide clearance track above Z = 5.0mm
            hull() {
                translate([x_entry, 0, 5.0])
                    cylinder(d = 11.0, h = 15.0);
                translate([x_lock, 0, 5.0])
                    cylinder(d = 11.0, h = 15.0);
            }
            // 0.8mm circular locking detent at x_lock so box cannot vibrate loose
            translate([x_lock, 0, 4.2])
                cylinder(d = 11.0, h = 15.0);
        }

        // B. Top-rim O-ring gasket groove (prints facing UP)
        translate([0, 0, outer_h - 1.6])
            difference() {
                rbox(oring_center_l + oring_d, oring_center_w + oring_d, 2.0, oring_center_r + oring_d/2);
                translate([0, 0, -0.5])
                    rbox(oring_center_l - oring_d, oring_center_w - oring_d, 3.0, oring_center_r - oring_d/2);
            }

        // C. Four corner M3 heat-set insert holes
        for (x = [-inner_l/2 + boss_offset, inner_l/2 - boss_offset])
            for (y = [-inner_w/2 + boss_offset, inner_w/2 - boss_offset])
                translate([x, y, outer_h - insert_depth])
                    cylinder(d = insert_d, h = insert_depth + 1.0);

        // D. M12 cable gland hole + inner locknut wrench recess (+X wall, centered at Y=0)
        m12_y_pos = include_sma_hole ? -12.0 : 0.0;
        translate([inner_l/2 - 2.0, m12_y_pos, bottom_t + 30.0])
            rotate([0, 90, 0]) {
                cylinder(d = m12_d, h = wall + 4.0);
                cylinder(d = 21.0, h = 2.0 + max(0, wall - m12_wall_t));
            }

        // E. Optional SMA bulkhead hole (+X wall, disabled by default for internal 82mm wire antenna)
        if (include_sma_hole) {
            translate([inner_l/2 - 2.0, 18.0, bottom_t + 34.0])
                rotate([0, 90, 0]) {
                    cylinder(d = sma_d, h = wall + 4.0);
                    cylinder(d = 14.5, h = 2.0 + max(0, wall - sma_wall_t));
                }
        }

        // F. Two diagonal M3 ProtoBoard mounting holes at (-1,-1) & (+1,+1) (unobstructed screwdriver access; clear of Wagos & antenna)
        for (ix = [-1, 1]) {
            iy = ix; // Diagonal pair (-1,-1) and (+1,+1)
            boss_x = ix * (pcb_hole_dx / 2) + pcb_offset_x;
            boss_y = iy * (pcb_hole_dy / 2);
            if (pcb_mount_use_inserts) {
                // Upper M3 heat-set insert bore (M3x4 or M3x5) + 0.5mm 45-deg lead-in chamfer
                translate([boss_x, boss_y, bottom_t + pcb_z - 5.5])
                    cylinder(d = insert_d, h = 6.0);
                translate([boss_x, boss_y, bottom_t + pcb_z - 0.5])
                    cylinder(d1 = insert_d, d2 = insert_d + 1.0, h = 0.52);
                // Lower Ø3.4mm screw-tip relief pocket down to 6.6mm total depth (fits M3x6 & M3x8; leaves 1.0mm solid floor)
                translate([boss_x, boss_y, bottom_t + pcb_z - 6.6])
                    cylinder(d = 3.4, h = 6.9);
            } else {
                // Direct M3 self-tapping pilot hole (fits M3x6 & M3x8)
                translate([boss_x, boss_y, bottom_t + pcb_z - 6.6])
                    cylinder(d = 2.75, h = 7.1);
                translate([boss_x, boss_y, bottom_t + pcb_z - 0.5])
                    cylinder(d1 = 2.75, d2 = 3.75, h = 0.52);
            }
        }
    }
}

// =============================================================================
// 2. WATERPROOF LID (Dedicated 4x M3x10mm screws + outer catch rim for snap-on canopy)
// =============================================================================
module enclosure_lid() {
    oring_center_l = inner_l + wall;
    oring_center_w = inner_w + wall;
    oring_center_r = inner_r + wall / 2;

    lip_outer_l = inner_l - 2 * lip_clearance;
    lip_outer_w = inner_w - 2 * lip_clearance;
    lip_r = max(0.8, inner_r - lip_clearance);
    lip_thick = 3.0;

    skirt_inner_l = outer_l + 1.2;
    skirt_inner_w = outer_w + 1.2;
    skirt_outer_l = outer_l + 4.0; // +0.4mm wider perimeter lip gives crisp 1.4mm catch ledge for snap-on solar_shield!
    skirt_outer_w = outer_w + 4.0;

    difference() {
        union() {
            // 1. Structural lid base plate (prints top-down at Z = 0..lid_t)
            rbox_chamfer_bottom(skirt_outer_l, skirt_outer_w, lid_t, outer_r + 2.0, 1.0);

            // 2. Outer perimeter drip-skirt ring overhanging top 2.5mm of enclosure walls (also acts as snap-catch for solar_shield)
            translate([0, 0, lid_t - 0.01])
                difference() {
                    rbox(skirt_outer_l, skirt_outer_w, 2.51, outer_r + 2.0);
                    translate([0, 0, -0.5])
                        rbox(skirt_inner_l, skirt_inner_w, 3.6, outer_r + 0.6);
                }

            // 3. Inner shear-alignment lip + internal cross-rib crush lattice
            translate([0, 0, lid_t])
                difference() {
                    union() {
                        difference() {
                            rbox(lip_outer_l, lip_outer_w, lid_rib_h, lip_r);
                            translate([0, 0, -0.5])
                                rbox(lip_outer_l - 2 * lip_thick, lip_outer_w - 2 * lip_thick, lid_rib_h + 1.0, max(0.5, lip_r - lip_thick));
                        }
                        intersection() {
                            rbox(lip_outer_l - 1.0, lip_outer_w - 1.0, lid_rib_h, lip_r);
                            union() {
                                for (x = [-inner_l/4, 0, inner_l/4])
                                    translate([x, 0, lid_rib_h/2])
                                        cube([3.2, lip_outer_w, lid_rib_h], center = true);
                                for (y = [-inner_w/6, inner_w/6])
                                    translate([0, y, lid_rib_h/2])
                                        cube([lip_outer_l, 3.2, lid_rib_h], center = true);
                            }
                        }
                    }
                    for (x = [-inner_l/2 + boss_offset, inner_l/2 - boss_offset])
                        for (y = [-inner_w/2 + boss_offset, inner_w/2 - boss_offset])
                            translate([x, y, -0.5])
                                cylinder(d = boss_d + 1.8, h = lid_rib_h + 1.0);
                }

            // 4. O-ring compression tongue
            translate([0, 0, lid_t])
                difference() {
                    rbox(oring_center_l + oring_d - 0.5, oring_center_w + oring_d - 0.5, 0.9, oring_center_r + (oring_d - 0.5)/2);
                    translate([0, 0, -0.5])
                        rbox(oring_center_l - oring_d + 0.5, oring_center_w - oring_d + 0.5, 2.0, oring_center_r - (oring_d - 0.5)/2);
                }
        }

        // Dedicated 4x M3x10mm counterbored holes with support-free sequential bridging
        for (x = [-inner_l/2 + boss_offset, inner_l/2 - boss_offset])
            for (y = [-inner_w/2 + boss_offset, inner_w/2 - boss_offset]) {
                translate([x, y, -0.1])
                    cylinder(d = 7.0, h = 2.3);
                translate([x, y, 2.15])
                    cube([7.0, 3.5, 0.3], center = true);
                translate([x, y, 2.40])
                    cube([3.5, 3.5, 0.3], center = true);
                translate([x, y, 2.45])
                    cylinder(d = 3.5, h = lid_t + 5.0);
            }
    }
}

// =============================================================================
// 3. TOOL-LESS SNAP-ON SOLAR CHIMNEY CANOPY (Zero screws! Encloses M12 gland & cable drop!)
// =============================================================================
module solar_shield() {
    skirt_outer_l = outer_l + 4.0; // 126.0
    skirt_outer_w = outer_w + 4.0; // 86.0
    shield_l = skirt_outer_l + shield_overhang + shield_gland_overhang; // 174.0
    shield_w = skirt_outer_w + 2 * shield_overhang;                     // 102.0
    shield_cx = (shield_gland_overhang - shield_overhang) / 2;          // +16.0
    shield_r = outer_r + 4.0;
    shroud_wall = 3.0;
    shroud_h = shield_air_gap + shield_side_drop;                       // 68.0 (bottom rim stops 1.5mm above Top Leg)
    // Inner surface of +-Y shroud wall is at +-48.0mm; lid outer edge is at +-43.0mm -> 5.0mm vertical air channel per side!

    difference() {
        union() {
            // 1. Sun-reflecting roof plate (prints flat at Z = 0..shield_t)
            translate([shield_cx, 0, 0])
                rbox_chamfer_bottom(shield_l, shield_w, shield_t, shield_r, 1.2);

            // 2. Full-height 5-sided solar-chimney shroud walls + enclosed +X M12 gland porch
            translate([shield_cx, 0, shield_t - 0.01])
                difference() {
                    rbox(shield_l, shield_w, shroud_h + 0.01, shield_r);
                    translate([0, 0, -0.5])
                        rbox(shield_l - 2 * shroud_wall, shield_w - 2 * shroud_wall, shroud_h + 1.0, max(1.0, shield_r - shroud_wall));
                }

            // 3. Underside roof stiffening ribs (2.6mm tall, leaves 5.4mm roof air gap)
            translate([shield_cx, 0, shield_t])
                intersection() {
                    rbox(shield_l - 4.0, shield_w - 4.0, 2.6, max(1.0, shield_r - 2.0));
                    union() {
                        for (x = [-inner_l/4, 0, inner_l/4])
                            translate([x - shield_cx, 0, 1.3])
                                cube([3.0, shield_w, 2.6], center = true);
                        for (y = [-inner_w/5, inner_w/5])
                            translate([0, y, 1.3])
                                cube([shield_l, 3.0, 2.6], center = true);
                    }
                }

            // 4. Four corner 8.0mm load-bearing rest pads (rest directly on flat top of enclosure_lid; zero screws!)
            for (x = [-inner_l/2 + boss_offset, inner_l/2 - boss_offset])
                for (y = [-inner_w/2 + boss_offset, inner_w/2 - boss_offset])
                    translate([x, y, shield_t - 0.01]) {
                        cylinder(d1 = 15.0, d2 = 12.0, h = 2.5);
                        cylinder(d = 12.0, h = shield_air_gap + 0.01);
                    }

            // 5. Four Tool-Less Compliant PETG Snap-Clip Cantilevers (2 per +-Y side, gripping under enclosure_lid's drip skirt!)
            //    - Placed at X = +-24.0mm (12mm wide -> X ∈ [+-18, +-30]), 100% clear of outer shroud exhaust vents!
            //    - Anchored cleanly to the solid 3.2mm roof plate with a 4.0mm flared root; 45-deg symmetric barb -> 0 supports!
            for (x_clip = [-24.0, 24.0])
                for (y_sign = [-1, 1]) {
                    arm_y = y_sign * (skirt_outer_w / 2 + 1.5); // 44.5mm (2.4mm thick arm, 2.3mm flex gap to outer shroud wall!)
                    // Solid continuous vertical cantilever stem from roof (Z = shield_t) all the way through barb (Z = 24.5mm)
                    hull() {
                        translate([x_clip, arm_y + y_sign * 0.6, shield_t + 0.8])
                            cube([12.0, 3.8, 1.6], center = true);
                        translate([x_clip, arm_y, shield_t + 4.0])
                            cube([12.0, 2.4, 2.0], center = true);
                    }
                    translate([x_clip, arm_y, shield_t + 10.8])
                        cube([12.0, 2.4, 21.6], center = true);

                    // 45-deg self-supporting symmetric snap barb hooking 1.05mm under enclosure_lid drip skirt (Z_lid_bottom = 18.7mm)
                    hull() {
                        translate([x_clip, arm_y, shield_t + shield_air_gap + lid_t + 2.7])
                            cube([12.0, 2.4, 0.4], center = true);
                        translate([x_clip, arm_y - y_sign * 1.45, shield_t + shield_air_gap + lid_t + 4.3])
                            cube([12.0, 2.2, 0.8], center = true);
                        translate([x_clip, arm_y, shield_t + shield_air_gap + lid_t + 6.3])
                            cube([12.0, 2.4, 0.4], center = true);
                    }
                }

            // 6. Two X-axis locating bump stops (prevent longitudinal shift along the lid drip skirt; 0 overhang)
            for (x_stop = [-skirt_outer_l/2 - 1.5, skirt_outer_l/2 + 1.5])
                translate([x_stop, 0, shield_t + (shield_air_gap + 5.0)/2])
                    cube([2.4, 16.0, shield_air_gap + 5.0], center = true);
        }

        // A. Top perimeter hot-air exhaust vents — TRUE 45-DEG PEAKED ARCHES cut ONLY through outer 3mm shroud walls!
        //    Zero flat horizontal bridges, zero slicer support warnings, and NEVER intersects the internal snap-clips!
        //    A1. Six vents on +-Y outer walls at X = -48, 0, +48 (18mm clear of snap-clips at X = +-24!)
        for (x_v = [-48.0, 0.0, 48.0])
            for (y_sign = [-1, 1])
                hull() {
                    translate([x_v, y_sign * (shield_w/2 - shroud_wall/2), shield_t + 3.8])
                        cube([10.0, shroud_wall + 2.0, 3.6], center = true);
                    translate([x_v, y_sign * (shield_w/2 - shroud_wall/2), shield_t + 10.6])
                        cube([0.4, shroud_wall + 2.0, 0.2], center = true);
                }
        //    A2. Four vents on +-X outer walls at Y = -22, +22 (cuts ONLY the outer 3mm -X and +X porch walls!)
        for (y_v = [-22.0, 22.0])
            for (x_wall = [shield_cx - shield_l/2 + shroud_wall/2, shield_cx + shield_l/2 - shroud_wall/2])
                hull() {
                    translate([x_wall, y_v, shield_t + 3.8])
                        cube([shroud_wall + 2.0, 10.0, 3.6], center = true);
                    translate([x_wall, y_v, shield_t + 10.6])
                        cube([shroud_wall + 2.0, 0.4, 0.2], center = true);
                }

        // B. Bottom cool-air intake notches on +-Y outer walls (45-deg self-supporting trapezoids opening at top of print -> 0 supports!)
        for (x_in = [-44.0, 0.0, 44.0])
            for (y_sign = [-1, 1])
                hull() {
                    translate([x_in, y_sign * (shield_w/2 - shroud_wall/2), shield_t + shroud_h - 8.0])
                        cube([6.0, shroud_wall + 2.0, 0.4], center = true);
                    translate([x_in, y_sign * (shield_w/2 - shroud_wall/2), shield_t + shroud_h + 1.0])
                        cube([24.0, shroud_wall + 2.0, 0.4], center = true);
                }

        // C. Compact bottom-rim 45-deg trapezoid notch on -X wall ONLY to clear main_enclosure's far -X inline keyhole tab (26mm x 12.5mm)
        hull() {
            translate([shield_cx - shield_l/2 + shroud_wall/2, 0, shield_t + shroud_h - 12.5])
                cube([shroud_wall + 2.0, 18.0, 0.4], center = true);
            translate([shield_cx - shield_l/2 + shroud_wall/2, 0, shield_t + shroud_h + 1.0])
                cube([shroud_wall + 2.0, 45.0, 0.4], center = true);
        }

        // D. Subtle bottom-rim 45-deg intake notch on +X porch outer wall (clears Top Arm while keeping cable 100% shaded!)
        hull() {
            translate([shield_cx + shield_l/2 - shroud_wall/2, 0, shield_t + shroud_h - 7.5])
                cube([shroud_wall + 2.0, 26.0, 0.4], center = true);
            translate([shield_cx + shield_l/2 - shroud_wall/2, 0, shield_t + shroud_h + 1.0])
                cube([shroud_wall + 2.0, 43.0, 0.4], center = true);
        }
    }
}

// =============================================================================
// 4. MONOLITHIC OVER-THE-EDGE C-CLAMP ARM
//    Prints flat on its side (Z = 0..36mm) so PETG perimeters wrap unbroken around both C-bends.
//    100% CONCRETE-ISOLATED SIDE SNAP-IN CONDUIT (Adapted for 5.0-5.4 mm Cat5e UTP cable!):
//      - 2.2mm of solid unbroken PETG separates the cable from the concrete lid EVERYWHERE,
//        including concentric rounded R=2.2..8.4mm arcs wrapping both sharp 90-deg concrete corners!
//      - 2.6mm of solid outer PETG armor shields the cable from sun, trimmers & impacts.
//      - 5.0mm Cat5e UTP cable presses sideways by thumb past single-sided outer-wall retention clips
//        (6.2mm wide x 9.0mm deep channel, exact 5.00mm CAD clear throat -> effortless thumb snap-in, 0 supports!).
// =============================================================================
module c_clamp_arm() {
    arm_w = 36.0;                                // Printed Z height (36mm wide structural spine)
    jaw_gap = lid_thickness + lid_jaw_clearance; // 54.1mm exact root opening for 54.1mm concrete lid (zero rattle!)
    wall_t = lid_seat_height;                    // Uniform 11.0mm brick-to-lid seat height (exact match with cad/rim_ring.scad saddles!)
    top_leg_l = 226.0;                           // Top reach onto lid (holds main_enclosure keyhole pins at Y = 71 & 217 mm)
    bot_leg_l = 115.0;                           // Streamlined bottom leg: covers full 70mm brick shelf + 45mm inward; clears all PVC spokes!

    // Concrete-isolated cable conduit parameters (carved cleanly from Z = arm_w down to Z = 27.0mm for 5.0mm Cat5e UTP)
    iso_wall = 2.2;                              // Solid PETG wall keeping cable 100% separated from sharp concrete lid edges!
    chan_w = 6.2;                                // Spacious 6.2mm pocket width for 5.0-5.4mm Cat5e UTP cable
    chan_r_in = iso_wall;                        // 2.2mm inner arc radius centered directly on concrete corner (+-27.05, 0)
    chan_r_out = iso_wall + chan_w;              // 8.4mm outer arc radius (leaves 11.0 - 8.4 = 2.6mm solid outer armor!)
    chan_mid = iso_wall + chan_w / 2;            // 5.30mm centerline offset from concrete faces
    chan_z_bot = 27.0;                           // Bottom of 9.0mm-deep cable trench (recesses 5.0mm UTP fully below clip; 27mm solid below!)
    tab_protrude = 1.20;                         // Single-sided outer-wall tab -> exact 6.20 - 1.20 = 5.00mm CAD clear throat!

    module snap_clip_y(x_center, y_pos, outer_sign) {
        // Single-sided retention clip on the OUTER armor wall only (33.7-deg support-free underside + smooth top entry chamfer)
        x_wall = x_center + outer_sign * (chan_w / 2);
        x_tip  = x_center + outer_sign * (chan_w / 2 - tab_protrude);
        hull() {
            translate([x_wall + outer_sign * 0.2, y_pos, arm_w - 3.1])
                cube([0.4, 5.0, 0.2], center = true);
            translate([x_tip + outer_sign * 0.2, y_pos, arm_w - 1.3])
                cube([0.4, 5.0, 0.4], center = true);
            translate([x_wall + outer_sign * 0.2, y_pos, arm_w - 0.1])
                cube([0.4, 5.0, 0.2], center = true);
        }
    }

    module snap_clip_x(x_pos, y_center, outer_sign) {
        // Single-sided retention clip on the OUTER spine wall only (outer_sign = -1 for -Y outer spine)
        y_wall = y_center + outer_sign * (chan_w / 2);
        y_tip  = y_center + outer_sign * (chan_w / 2 - tab_protrude);
        hull() {
            translate([x_pos, y_wall + outer_sign * 0.2, arm_w - 3.1])
                cube([5.0, 0.4, 0.2], center = true);
            translate([x_pos, y_tip + outer_sign * 0.2, arm_w - 1.3])
                cube([5.0, 0.4, 0.4], center = true);
            translate([x_pos, y_wall + outer_sign * 0.2, arm_w - 0.1])
                cube([5.0, 0.4, 0.2], center = true);
        }
    }

    union() {
        difference() {
            union() {
                // 1. Monolithic C-arm outer body: exact R=wall_t concentric corners at concrete edge (Y=0), crisp far tips
                difference() {
                    hull() {
                        // Front corners strictly concentric with concrete lid corners (+-27.05, 0)
                        for (sx = [-1, 1])
                            translate([sx * jaw_gap/2, 0, 0])
                                cylinder(r = wall_t, h = arm_w);
                        // Rear end at Y = top_leg_l (flat full-width land past Screw #2 at Y=217mm!)
                        translate([0, top_leg_l - 3.0, 0])
                            rbox(jaw_gap + 2 * wall_t, 6.0, arm_w, 3.0);
                    }

                    // Cut out the 54.1mm concrete lid jaw interior (X = -27.05..+27.05, Y = 0..228)
                    translate([0, (top_leg_l + 4.0)/2, -1.0])
                        rbox(jaw_gap, top_leg_l + 4.0, arm_w + 2.0, 1.5);

                    // Smooth entry lead-in bevel at Top Leg far tip (Y = 214..226mm -> opens to 55.8mm for easy push-on)
                    hull() {
                        translate([-jaw_gap/2, top_leg_l - 12.0, arm_w/2])
                            cube([0.2, 0.2, arm_w + 2.0], center = true);
                        translate([-(jaw_gap/2 + 1.8), top_leg_l + 1.0, arm_w/2])
                            cube([3.6, 2.0, arm_w + 2.0], center = true);
                    }

                    // Trim streamlined Bottom Leg cleanly past bot_leg_l (115mm) with smooth 45-deg entry bevels
                    translate([jaw_gap/2 + wall_t/2, (bot_leg_l + top_leg_l + 6.0)/2, arm_w/2])
                        cube([wall_t + 4.0, (top_leg_l - bot_leg_l) + 6.0, arm_w + 2.0], center = true);
                    translate([jaw_gap/2, bot_leg_l, arm_w/2])
                        rotate([0, 0, 45])
                            cube([4.0, 4.0, arm_w + 2.0], center = true);
                    translate([jaw_gap/2 + wall_t, bot_leg_l, arm_w/2])
                        rotate([0, 0, 45])
                            cube([4.0, 4.0, arm_w + 2.0], center = true);
                }

                // 2. Active Friction-Grip Inner Taper along Top Leg underside (keeps outer box face & bottom arm 100% flat!)
                //    Each slice anchors 1.0mm into Top Leg wall (X = -(jaw_gap/2 + 1.0), 1.2mm clear of cable conduit!)
                //    and projects EXACTLY taper_mm inward from -jaw_gap/2:
                //    - Y = 0..38mm   : taper = 0.0mm -> 54.1mm exact root opening (zero corner binding on rough concrete edge)
                //    - Y = 85mm      : taper = 1.0mm -> 53.1mm gap (~2.2 kgf friction clamp at only 0.12% PETG strain!)
                //    - Y = 212mm     : taper = 2.5mm -> 51.6mm gap (prevents far-end rattle/lift; clears at Y = 214..226 lead-in)
                hull() {
                    translate([-(jaw_gap/2 + 0.5), 38.0, arm_w/2])
                        cube([1.0, 2.0, arm_w], center = true);
                    translate([-jaw_gap/2 + (1.0 - 1.0)/2, 85.0, arm_w/2])
                        cube([1.0 + 1.0, 2.0, arm_w], center = true);
                }
                hull() {
                    translate([-jaw_gap/2 + (1.0 - 1.0)/2, 85.0, arm_w/2])
                        cube([1.0 + 1.0, 2.0, arm_w], center = true);
                    translate([-jaw_gap/2 + (2.5 - 1.0)/2, 212.0, arm_w/2])
                        cube([1.0 + 2.5, 2.0, arm_w], center = true);
                }
                hull() {
                    translate([-jaw_gap/2 + (2.5 - 1.0)/2, 212.0, arm_w/2])
                        cube([1.0 + 2.5, 2.0, arm_w], center = true);
                    translate([-(jaw_gap/2 + 0.5), 218.0, arm_w/2])
                        cube([1.0, 2.0, arm_w], center = true);
                }
            }

            // A. 100% CONCRETE-ISOLATED SIDE SNAP-IN CONDUIT (Z = 27.0..36.0mm, open on +Z side -> 0 supports!)
            //    A1. Straight run inside Top Leg (Y = 0..+48mm; 2.2mm solid PETG wall from concrete!)
            translate([-(jaw_gap/2 + chan_mid), 24.0, chan_z_bot + (arm_w - chan_z_bot + 2.0)/2])
                cube([chan_w, 48.0, arm_w - chan_z_bot + 2.0], center = true);

            //    A2. Straight run inside Outer Spine (X = -27.05..+27.05; 2.2mm from concrete, 2.6mm outer armor!)
            translate([0, -chan_mid, chan_z_bot + (arm_w - chan_z_bot + 2.0)/2])
                cube([jaw_gap + 0.2, chan_w, arm_w - chan_z_bot + 2.0], center = true);

            //    A3. Straight run inside Bottom Arm (Y = 0..+84mm -> crosses full 70mm brick shelf + 14mm past inner brick edge!)
            translate([jaw_gap/2 + chan_mid, 42.0, chan_z_bot + (arm_w - chan_z_bot + 2.0)/2])
                cube([chan_w, 84.0, arm_w - chan_z_bot + 2.0], center = true);

            //    A4. TWO CONCENTRIC CIRCULAR QUARTER-ARC CORNERS (R_in=2.2mm, R_out=8.4mm centered on sharp concrete corners!)
            for (sx = [-1, 1])
                translate([sx * jaw_gap/2, 0, chan_z_bot])
                    intersection() {
                        difference() {
                            cylinder(r = chan_r_out, h = arm_w - chan_z_bot + 2.0);
                            translate([0, 0, -0.5])
                                cylinder(r = chan_r_in, h = arm_w - chan_z_bot + 3.0);
                        }
                        translate([sx * (chan_r_out + 1.0)/2, -(chan_r_out + 1.0)/2, (arm_w - chan_z_bot)/2])
                            cube([chan_r_out + 1.0, chan_r_out + 1.0, arm_w - chan_z_bot + 6.0], center = true);
                    }

            //    A5. Smooth Top-Leg Outer Exit Port at Y = 42..54mm (sweeps cleanly out into solar_shield's +X porch!)
            hull() {
                translate([-(jaw_gap/2 + chan_mid), 44.0, chan_z_bot + (arm_w - chan_z_bot + 2.0)/2])
                    cube([chan_w, 4.0, arm_w - chan_z_bot + 2.0], center = true);
                translate([-(jaw_gap/2 + wall_t), 50.0, chan_z_bot + (arm_w - chan_z_bot + 2.0)/2])
                    cube([4.0, 10.0, arm_w - chan_z_bot + 2.0], center = true);
            }

            //    A6. Smooth Bottom-Arm Outer Exit Ramp at Y = 82..98mm (aligned directly with Saddle A's 82.5mm cable exit!)
            hull() {
                translate([jaw_gap/2 + chan_mid, 82.0, chan_z_bot + (arm_w - chan_z_bot + 2.0)/2])
                    cube([chan_w, 4.0, arm_w - chan_z_bot + 2.0], center = true);
                translate([jaw_gap/2 + wall_t, 91.0, chan_z_bot + (arm_w - chan_z_bot + 2.0)/2])
                    cube([4.0, 14.0, arm_w - chan_z_bot + 2.0], center = true);
            }

            // B. Two Inline M5 Keyhole Mount Screws for main_enclosure (Y = 71.0 & 217.0 mm, Z = arm_w/2 = 18.0 mm — 100% solid zone!)
            //    Hex nut pockets extend +3.0mm inward so they open cleanly through the inner friction-grip taper (M5x16mm still exact!)
            for (y_box = [box_center_y_lid - keyhole_x_gland, box_center_y_lid - keyhole_x_far])
                translate([-(jaw_gap/2 + wall_t/2), y_box, arm_w / 2])
                    rotate([0, 90, 0]) {
                        cylinder(d = 5.4, h = wall_t + 8.0, center = true);
                        translate([0, 0, wall_t/2 - 4.2])
                            cylinder(d = m5_nut_d, h = 7.6, $fn = 6);
                        translate([0, 0, wall_t/2 - 6.0])
                            cylinder(d1 = 5.4, d2 = m5_nut_d, h = 1.9, $fn = 6);
                    }
        }

        // C. Discrete Single-Sided Outer-Wall Snap-In Cable Retention Clips (exact 5.00mm CAD clear throat for 5.0mm Cat5e UTP!)
        //    Placed on the outer armor wall only -> effortless thumb press-in, never pinches against concrete-side barrier!
        snap_clip_y(-(jaw_gap/2 + chan_mid), 10.0, -1);
        snap_clip_y(-(jaw_gap/2 + chan_mid), 34.0, -1);
        snap_clip_x(-14.0, -chan_mid, -1);
        snap_clip_x( 14.0, -chan_mid, -1);
        snap_clip_y(jaw_gap/2 + chan_mid, 12.0, 1);
        snap_clip_y(jaw_gap/2 + chan_mid, 46.0, 1);
        snap_clip_y(jaw_gap/2 + chan_mid, 74.0, 1);
    }
}

// =============================================================================
// 5. OPTIONAL PRINTABLE TPU GASKET (if not using standard 2.4mm O-ring cord)
// =============================================================================
module printable_tpu_gasket() {
    oring_center_l = inner_l + wall;
    oring_center_w = inner_w + wall;
    oring_center_r = inner_r + wall / 2;
    gasket_w = oring_d - 0.3;

    difference() {
        rbox(oring_center_l + gasket_w, oring_center_w + gasket_w, 2.2, oring_center_r + gasket_w/2);
        translate([0, 0, -0.5])
            rbox(oring_center_l - gasket_w, oring_center_w - gasket_w, 3.2, oring_center_r - gasket_w/2);
    }
}

// =============================================================================
// 6 & 7. DEEP-CHIMNEY 120-DEG PVC TRIPOD HUB & BOTTOM SENSOR HEAD (Ø20 mm PVC-U)
//        - Pairs with the 3x integrated saddles on the bolted 360-deg ring (cad/rim_ring.scad)
//          and the proud-horn sensor cup & XPS flange (cad/sensor_cup_and_baffle.scad).
//        - 100% support-free PETG prints (45-deg teardrop bores + upward-opening split slots).
// =============================================================================

// Support-free horizontal cylindrical bore along +Y with exact 45-deg tangent teardrop crown toward +Z
module pvc_teardrop_bore_y(bore_d, length) {
    r = bore_d / 2;
    hull() {
        rotate([-90, 0, 0])
            cylinder(r = r, h = length);
        translate([0, length / 2, r * 1.414])
            cube([0.6, length, 0.2], center = true);
    }
}

// 6. 120-DEG 3-WAY HORIZONTAL + VERTICAL PVC TRIPOD HUB (1x — prints UPSIDE-DOWN flat on Z = 0, 0 supports!)
//    Z = 0 = flat top roof closest to lid (installed -16 mm below lid -> 5 mm clear below c_clamp_arm!).
//    3x horizontal Ø20.4 mm spoke sockets at Z = 16 mm (installed -32 mm -> exact 0.00 mm level with all 3 ring saddles!).
//    Vertical Ø20.4 mm drop barrel rises straight UP (+Z = 30..76 mm) with 3x 45-deg gussets + offset M5x35 anti-drop pin!
module pvc_tripod_hub() {
    bore_d = pvc_pipe_od + pvc_socket_clearance; // 20.4 mm
    arm_len = 52.0;                              // r = 16..52 -> 36 mm deep spoke sockets
    pipe_z = 16.0;                               // Horizontal spoke centerline (installed -32 mm below lid)
    hub_h = 35.0;                                // Flush with full-length spoke crown (Z = 0..35 mm -> 0 cantilevers!)
    vert_top_z = 76.0;                           // 47 mm deep vertical drop-pipe socket (Z = 29..76 mm)
    barrel_od = 29.6;                            // 4.6 mm solid PETG wall around Ø20.4 mm vertical pipe
    slot_w = 2.6;
    ear_span = 18.0;                             // 18 mm split pinch ear width -> M5x25 bolts exact!
    pin_z = 62.0;                                // Offset M5x35 anti-drop vertical through-pin height
    pin_offset = 3.5;                            // 3.5 mm chord offset -> leaves 9.8 mm clear corridor for 4.2 mm cable!

    difference() {
        union() {
            // 1. Solid Central Core Cylinder (Ø40 mm, Z = 0..hub_h, prints dead-flat on Z = 0 bed!)
            cylinder(d = 40.0, h = hub_h);

            // 2. Three 120-Deg Radial Spoke Socket Arms + Full-Length Closed Crown + 45-Deg Vertical Gussets
            for (ang = [0, 120, 240])
                rotate([0, 0, ang]) {
                    // Lower flat-bottomed arm housing (Z = 0..23, 30 mm wide -> 0 bottom overhang!)
                    translate([0, arm_len / 2, 11.5])
                        cube([30.0, arm_len, 23.0], center = true);
                    // Full-length upward-narrowing transition to 18.0 mm crown (Y = 0..52, Z = 22..26 -> 0 overhang!)
                    hull() {
                        translate([0, arm_len / 2, 22.0])
                            cube([30.0, arm_len, 2.0], center = true);
                        translate([0, arm_len / 2, 26.0])
                            cube([ear_span, arm_len, 2.0], center = true);
                    }
                    // Full-length 18.0 mm upper crown / pinch ears (Y = 0..52, Z = 26..35 -> solid closed arch over teardrop bore!)
                    translate([0, arm_len / 2, 30.5])
                        cube([ear_span, arm_len, 9.0], center = true);

                    // 45-deg reinforcing vertical gusset web seated 100% ON solid closed crown (Y = 12..26, Z = 34..52 -> 0 cantilever!)
                    hull() {
                        translate([0, 19.0, hub_h - 1.0])
                            cube([6.4, 14.0, 2.0], center = true);
                        translate([0, 14.5, hub_h + 17.0])
                            cube([6.4, 2.0, 2.0], center = true);
                    }
                }

            // 3. Vertical Drop-Pipe Socket Barrel (Z = 0..76 mm, Ø29.6 mm -> prints straight vertically, 0 supports!)
            cylinder(d = barrel_od, h = vert_top_z);

            // 4. Flat Wrench & Captive Hex Nut Bosses for Offset M5x35 Anti-Drop Through-Pin at Z = 62.0 (runs along X!)
            //    Offset -3.5 mm in Y (away from Spoke 0 at +Y -> 9.8 mm clear cable corridor facing Spoke 0!)
            hull() {
                translate([0, -pin_offset, pin_z - 12.0])
                    cube([barrel_od - 10.0, 13.0, 2.0], center = true);
                translate([0, -pin_offset, pin_z])
                    cube([barrel_od, 13.0, 14.0], center = true);
            }
        }

        // A. Central Hollow Cable Sweep Chamber (Ø16.5 mm, Z = 5.0..27.0 -> 5.0 mm solid flat roof on bed = ZERO bridging!)
        translate([0, 0, 5.0])
            cylinder(d = 16.5, h = 23.0);
        //    45-deg self-supporting widening step from Ø16.5 mm cable chamber up to Ø20.4 mm vertical pipe stop shoulder (Z = 27..29 mm!)
        translate([0, 0, 27.0])
            cylinder(d1 = 16.5, d2 = bore_d, h = 2.1);

        // B. Vertical Ø20.4 mm Drop-Pipe Socket (Z = 29.0..78.0 -> 47 mm engagement; stops cleanly at Z = 29.0 above horizontal spokes!)
        translate([0, 0, 29.0])
            cylinder(d = bore_d, h = vert_top_z - 27.0);
        //    1.0 mm top lead-in chamfer on vertical bore for effortless pipe insertion
        translate([0, 0, vert_top_z - 1.0])
            cylinder(d1 = bore_d, d2 = bore_d + 2.0, h = 1.2);

        // C. Three 120-Deg Horizontal Teardrop PVC Spoke Bores + Internal Stop Shoulders + Split Pinch Clamps + M5x25 Bolts
        for (ang = [0, 120, 240])
            rotate([0, 0, ang]) {
                // Ø14.0 mm teardrop inner cable passage connecting spoke cleanly into central Ø16.5 mm cable chamber (r = 0..17 mm)
                translate([0, 0.0, pipe_z])
                    pvc_teardrop_bore_y(14.0, 17.5);
                // Ø20.4 mm teardrop PVC spoke socket from r = 16.0..56.0 (36 mm deep; spoke bottoms out cleanly at r = 16.0!)
                translate([0, 16.0, pipe_z])
                    pvc_teardrop_bore_y(bore_d, arm_len - 12.0);
                // Upward-opening 2.6 mm split pinch slot (Y = 28..56, Z = 16..38 -> 0 supports!)
                translate([0, 42.0, pipe_z + 11.5])
                    cube([slot_w, 28.0, 23.0], center = true);
                // M5x25 tangential pinch bolt + anti-spin captive M5 hex nut (60-deg pointed roof at +Z -> 0 overhang!)
                translate([0, 41.0, 30.5])
                    rotate([0, 90, 0]) {
                        cylinder(d = 5.4, h = ear_span + 4.0, center = true);
                        translate([0, 0, ear_span / 2 - 2.4])
                            cylinder(d = m5_nut_d, h = 4.0, $fn = 6);
                    }
            }

        // D. Offset M5x35 Anti-Drop Vertical Through-Pin Hole + Captive M5 Hex Nut at Z = 62.0, Y = -3.5 mm
        //    Drill one 5.5 mm hole through the inserted RLM 20 pipe using this barrel as a drill jig -> drop-proof!
        translate([0, -pin_offset, pin_z])
            rotate([0, 90, 0]) {
                cylinder(d = 5.4, h = barrel_od + 4.0, center = true);
                translate([0, 0, barrel_od / 2 - 2.4])
                    cylinder(d = m5_nut_d, h = 4.0, $fn = 6);
            }
    }
}

// Pure native OpenSCAD 100%-manifold right-handed internal ISO Metric M12x1.5 female thread cutter
// (12.00mm nominal major dia, 10.376mm nominal minor dia, 1.50mm pitch + 0.25mm Bambu A1 PETG radial clearance)
// Allows standard IP68 M12x1.5 cable glands (3-6.5mm) to screw directly into the flat Z=0 barrel bottom
// with a watertight 360-deg O-ring seal and ZERO internal locknut needed!
module m12x15_thread_cutter(depth = 8.0, clr = 0.25) {
    pitch = 1.50;                          // ISO M12x1.5 fine pitch (7.5 layers/turn @ 0.20mm -> crisp PETG threads!)
    r_maj = 12.00 / 2.0 + clr;             // 6.250 mm (Ø12.50 mm major root with clearance)
    r_min = 10.376 / 2.0 + clr * 0.9;      // 5.413 mm (Ø10.83 mm minor bore with clearance)
    r_in  = r_min - 0.15;                  // Buried cleanly inside core bore cylinder
    seg_per_turn = 32;
    turns = ceil((depth + 3.0) / pitch);
    steps = turns * seg_per_turn;

    // 4-point trapezoidal thread groove profile (r, dz) -> ~33-deg self-supporting flanks, 0.06*P non-overlapping turn gap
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

        // 45-deg bottom lead-in chamfer (Z = -0.1 .. 1.3mm) for effortless cross-thread-free M12 gland start
        translate([0, 0, -0.1])
            cylinder(d1 = 2 * r_maj + 0.8, d2 = 2 * r_min - 0.2, h = 1.4);
    }
}

// 7. PVC BOTTOM 4.0-DEG TILTED SENSOR HEAD WITH IP68 M12x1.5 BOTTOM GLAND (1x — prints FLAT on Z = 0, 0 supports!)
//    100% drop-in compatible with cad/sensor_cup_and_baffle.scad (110.0 mm M5 pitch, M5x25 bolts!).
//     HERMETIC PIPE SEAL + ZERO-KINK DRIP LOOP:
//       - Vertical Ø20.4 mm PVC barrel is cantilevered behind the SEN0311 rubber boot at socket_y = -52.0 mm.
//       - A precision printed M12x1.5 female thread opens straight down through a Ø26 mm mirror-flat Z=0 O-ring pad:
//         screw a standard IP68 M12x1.5 gland (3-6.5mm) straight in (no internal locknut needed!) to seal
//         the entire 84 cm PVC pipe & internal UTP splice dry against 100% RH / H2S septic vapor!
//       - Original 4.2 mm SEN0311 cable exits straight through the 14.5 mm boot (0-deg bend), forms a relaxed natural
//         R=16-18 mm drip loop (~22 mm below sensor face, >20 mm outside the 60-deg cone), and enters straight up the M12 gland.
module pvc_bottom_sensor_head() {
    bore_d = pvc_pipe_od + pvc_socket_clearance; // 20.4 mm
    base_h = 11.5;                               // Matches sensor_cup 13.0mm grip + 7.0mm base + 4.0mm nut = 24.0mm (M5x25 exact!)
    barrel_od = 29.6;
    barrel_h = 48.0;                             // 38.2 mm deep PVC socket (local Z = 9.8..48.0 -> world Z = 11.8..50.0 mm!)
    socket_y = -52.0;                            // Offset behind 14.5 mm boot -> Ø26mm flat M12 O-ring pad + smooth drip loop!
    pin_z = 31.0;                                // Center of 38.2 mm PVC engagement (local Z = 9.8..48.0 mm)
    pin_offset = 3.5;                            // Offset +3.5 mm toward +Y -> leaves 9.8 mm clear corridor for cable!

    module on_pipe_axis() {
        translate([0, socket_y, 2.0])
            rotate([sensor_tilt_deg, 0, 0])
                children();
    }

    difference() {
        union() {
            // 1. Flat 126 x 42 mm Unbroken Sealed Sensor Backplate (Z = 0 = flat mating face against sensor_cup silicone groove!)
            rbox_chamfer_bottom(plate_l, plate_w, base_h, 5.0, 0.8);

            // 2. Full-Height Flared Cantilevered Bridge Neck + Ø32 mm Flat M12 O-Ring Sealing Base (100% flat on Z = 0 -> ZERO overhang!)
            hull() {
                translate([0, -14.0, 0])
                    rbox(56.0, 14.0, base_h, 4.0);
                translate([0, socket_y, 0])
                    cylinder(d = 32.0, h = base_h);
            }

            // 3. Smooth 45-Deg Structural Gusset Web Tying Flared Bridge Cleanly Into the Tilted Barrel (100% inside Z=0 footprint!)
            hull() {
                translate([0, -14.0, base_h - 1.0])
                    rbox(54.0, 14.0, 2.0, 4.0);
                translate([0, socket_y, base_h - 1.0])
                    cylinder(d = 31.0, h = 2.0);
                on_pipe_axis()
                    translate([0, 0, 22.0])
                        cylinder(d = barrel_od, h = 2.0);
            }

            // 4. 4.0-Deg Tilted Vertical PVC Socket Barrel (lowest rim Z = 2.0 - 14.8*sin(4°) = +0.97 mm > 0 -> zero Z<0 protrusion!)
            on_pipe_axis() {
                cylinder(d = barrel_od, h = barrel_h);
                // Flat wrench & captive M5 hex nut bosses for offset M5x35 anti-drop through-pin (40-deg lower taper -> 0 supports!)
                hull() {
                    translate([0, pin_offset, pin_z - 12.0])
                        cube([barrel_od - 10.0, 13.0, 2.0], center = true);
                    translate([0, pin_offset, pin_z])
                        cube([barrel_od, 13.0, 14.0], center = true);
                }
            }
        }

        // A. Two M5 Sensor-Clamping Holes + Upward-Opening Captive M5 Hex Nut Pockets at 110.0 mm Pitch (0 supports!)
        for (x_sen = [-standoff_pitch / 2, standoff_pitch / 2])
            translate([x_sen, 0, 0]) {
                translate([0, 0, -1.0])
                    cylinder(d = 5.4, h = base_h + 4.0);
                // Captive M5 hex nut opens straight UP (+Z = 7.0..12.5) -> zero overhang!
                translate([0, 0, 7.0])
                    cylinder(d = m5_nut_d, h = base_h, $fn = 6);
            }

        // B1. Strictly Vertical Printed M12x1.5 Female Thread at [0, socket_y, 0] (Z = 0..8.0 mm)
        //     Perpendicular to Z=0 so the M12 gland's rubber O-ring compresses 100% flat & airtight against the Ø26 mm build-plate pad!
        translate([0, socket_y, 0.0])
            m12x15_thread_cutter(depth = 8.0, clr = 0.25);

        // B2. Vertical Ø20.4 mm PVC Drop-Pipe Socket + 45-Deg Self-Supporting Internal Stop Cone (0 supports, 0 cantilevers!)
        on_pipe_axis() {
            // PVC socket bore: local Z = 9.8..48.0 (world Z ~ 11.8..50.0 -> 38.2 mm deep PVC engagement!)
            translate([0, 0, 9.8])
                cylinder(d = bore_d, h = barrel_h - 7.8);
            translate([0, 0, barrel_h - 1.0])
                cylinder(d1 = bore_d, d2 = bore_d + 2.0, h = 1.4);
            // 45-deg self-supporting conical pipe stop widening cleanly from Ø11.8 mm (above M12 thread) to Ø20.4 mm over 4.3 mm rise!
            translate([0, 0, 5.5])
                cylinder(d1 = 11.8, d2 = bore_d, h = 4.35);
        }

        // C. Shallow 45-Deg Pointed Under-Bridge Rubber-Boot Relief Arch (Y = -38.0..-21.0, 0 supports!)
        //    - Stops at Y = -21.0 -> leaves the entire 126 x 42 mm sensor backplate (Y ∈ [-21, +21]) 100% solid & unbroken!
        //    - Stops at Y = -38.0 -> leaves a full Ø26 mm unbroken flat Z=0 O-ring sealing pad (Y ∈ [-65, -39]) around the M12 gland!
        hull() {
            translate([0, -29.5, -0.1])
                cube([12.0, 17.0, 0.4], center = true);
            translate([0, -29.5, 5.7])
                cube([0.6, 17.0, 0.2], center = true);
        }

        // D. Offset M5x35 Anti-Drop Through-Pin Hole + Captive M5 Hex Nut (60-deg pointed roof at +Z -> 0 overhang!)
        on_pipe_axis()
            translate([0, pin_offset, pin_z])
                rotate([0, 90, 0]) {
                    cylinder(d = 5.4, h = barrel_od + 4.0, center = true);
                    translate([0, 0, barrel_od / 2 - 2.4])
                        cylinder(d = m5_nut_d, h = 4.0, $fn = 6);
                }
    }
}

// Render controller (strictly 1 model -> 1 STL, matching export_stl.sh)
if (part_to_render == "enclosure") {
    main_enclosure();
} else if (part_to_render == "lid") {
    enclosure_lid();
} else if (part_to_render == "shield") {
    solar_shield();
} else if (part_to_render == "c_arm") {
    c_clamp_arm();
} else if (part_to_render == "pvc_hub") {
    pvc_tripod_hub();
} else if (part_to_render == "pvc_head") {
    pvc_bottom_sensor_head();
} else if (part_to_render == "gasket") {
    printable_tpu_gasket();
}
