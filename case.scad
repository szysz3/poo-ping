/* [Render Selection] */
// Choose which part to generate in Parametric Model Maker
part_to_render = "all"; // [all:All Parts (Print Plate), enclosure:Main Enclosure, lid:Heavy-Duty Lid, bracket:SEN0311 Front Bracket, back_cover:SEN0311 Back Cover, gasket:Printable TPU Gasket]

/* [Enclosure Dimensions] */
inner_l = 112.0; // [60:1:200]
inner_w = 72.0;  // [40:1:160]
inner_h = 52.0;  // [30:1:150]

// Wall thickness (5.0mm recommended for winter step-resistance)
wall = 5.0;      // [3.2:0.2:8.0]
// Floor thickness
bottom_t = 4.5;  // [3.0:0.5:8.0]
// Lid base thickness (excluding internal stiffening ribs and drip skirt)
lid_t = 5.0;     // [3.5:0.5:8.0]
// Inner corner radius (outer radius scales automatically with wall)
inner_r = 3.0;   // [1.5:0.5:10.0]

/* [PCB & Hardware Mounts] */
// DFR-15088 (78x58mm ProtoBoard) mounting hole center-to-center spacing
// (76.7mm outer span - 3.5mm hole dia = 73.2mm; 56.4mm outer span - 3.5mm hole dia = 52.9mm)
pcb_hole_dx = 73.2;
pcb_hole_dy = 52.9;
pcb_z = 18.0;
pcb_offset_x = -3.0;

// M3 heat-set insert hole diameter (JUS-22039)
insert_d = 4.1;
// M3 heat-set insert depth
insert_depth = 6.5;
// M12 cable gland clearance hole (KAB-08513)
m12_d = 12.4;
// Remaining wall thickness for M12 cable gland threads
m12_wall_t = 3.5;
// Set to false to keep a single-hole enclosure (mount 868 MHz antenna internally inside RF-transparent PETG box)
include_sma_hole = false;
// SMA bulkhead clearance hole (ANT0004, used only when include_sma_hole = true)
sma_d = 6.5;
// Remaining wall thickness for SMA bulkhead threads
sma_wall_t = 2.2;
// Center-to-center Y spacing of external M5 keyhole mounting ears on main_enclosure (matches 100mm sensor bracket pitch)
enclosure_mount_pitch = 100.0;

/* [Waterproofing & Stiffening] */
// Diameter of O-ring cord or TPU gasket
oring_d = 2.4;
// Clearance tolerance between lid lip and box interior (0.50mm per side prevents PETG binding)
lip_clearance = 0.50;
// Height of internal lid stiffening ribs
lid_rib_h = 4.0;

/* [SEN0311 Ultrasonic Bracket Sandwich (Calibrated from Caliper Measurements)] */
// Protruding black transducer cylinder clearance diameter (measured 17.55mm)
horn_d = 18.4;
// Outer rubber transducer bezel counterbore diameter (measured ~22.5mm)
bezel_d = 23.6;
// Rubber bezel counterbore depth (4.2mm depth compresses the 4.4mm rubber bezel by 0.2mm to seal against H2S/water)
bezel_depth = 4.2;
// Center-to-center transducer spacing ((51.8mm outer + 16.7mm inner) / 2)
horn_spacing = 34.25;
// Main rectangular sensor body pocket dimensions (measured 63.1 x 29.5mm + 0.8mm clearance)
sensor_body_l = 63.9;
sensor_body_w = 30.3;
// Sensor rectangular pocket depth from pocket floor to top rim (measured 12.6mm body + 1.0mm extra depth margin)
sensor_box_h = 13.6;
// Mounting ear hole center-to-center spacing (75.9mm outer hole span - 3.3mm hole dia = 72.6mm; overall ear span 84.2mm)
sensor_ear_pitch = 72.6;
// Enclosed internal ear pocket span (84.2mm ear span + 1.0mm clearance = 85.2mm, fully enclosed inside walls)
sensor_ear_span = 85.2;
sensor_ear_w = 14.6;
// Height of M3 ear-mounting bosses above pocket floor (leaves 3.4mm for ear thickness + bezel compression preload)
sensor_ear_step_h = 9.2;
// Calibrated +Y cable strain-relief boss dimensions (measured 9.9mm wide x 3.2mm deep boss, 14.5mm total boot length)
cable_boss_w = 11.0;        // 9.9mm boss width + 1.1mm clearance
cable_boss_protrusion = 3.7; // 3.2mm boss depth + 0.5mm clearance beyond pocket wall
// Baseplate thickness (= 19.0mm overall thickness - 12.6mm box thickness so horn tips sit flush at Z=0)
bracket_base_h = 6.4;
// Back cover plate thickness (top layer of the sensor sandwich)
back_cover_t = 3.8;
// Bracket outer plate dimensions and M5 concrete anchor standoff spacing (110mm pitch clears 360-deg back cover skirt)
plate_l = 126.0;
plate_w = 42.0;
standoff_pitch = 110.0;
standoff_h = 28.0;

/* [Hidden] */
$fn = 64;
outer_l = inner_l + 2 * wall;
outer_w = inner_w + 2 * wall;
outer_h = inner_h + bottom_t;
outer_r = inner_r + wall;
boss_d = 11.0;
boss_offset = 4.0; // Center offset from inner wall

// Rounded box helper with safe minimum radius clamping
module rbox(l, w, h, r) {
    safe_r = max(0.5, min(r, min(l, w) / 2 - 0.1));
    hull() {
        for (x = [-l/2 + safe_r, l/2 - safe_r])
            for (y = [-w/2 + safe_r, w/2 - safe_r])
                translate([x, y, 0])
                    cylinder(r = safe_r, h = h);
    }
}

// Chamfered/reinforced rounded box for exterior base strength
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

module main_enclosure() {
    oring_center_l = inner_l + wall;
    oring_center_w = inner_w + wall;
    oring_center_r = inner_r + wall / 2;

    // Stop side-wall pilasters 6.0mm below the top rim so they never collide with the 4.0mm lid lip
    pilaster_h = inner_h - lid_rib_h - 2.0;

    difference() {
        union() {
            // 1. Heavy-duty outer shell with bottom chamfer
            difference() {
                rbox_chamfer_bottom(outer_l, outer_w, outer_h, outer_r, 1.5);
                translate([0, 0, bottom_t])
                    rbox(inner_l, inner_w, inner_h + 1, inner_r);
            }

            // 2. Corner lid-mounting posts fused into walls with flared roots
            intersection() {
                translate([0, 0, bottom_t])
                    rbox(inner_l + 2, inner_w + 2, inner_h, inner_r + 1);
                union() {
                    for (x = [-inner_l/2 + boss_offset, inner_l/2 - boss_offset])
                        for (y = [-inner_w/2 + boss_offset, inner_w/2 - boss_offset])
                            translate([x, y, bottom_t]) {
                                cylinder(d = boss_d, h = inner_h);
                                cylinder(d1 = boss_d + 4, d2 = boss_d, h = 8);
                            }
                }
            }

            // 3. Side-wall vertical crush-stiffening pilasters (stopped 6mm below rim with 45-deg top taper)
            for (y_sign = [-1, 1]) {
                hull() {
                    translate([pcb_offset_x, y_sign * (inner_w/2 - 1.2), bottom_t + (pilaster_h - 3.0)/2])
                        cube([5.0, 2.8, pilaster_h - 3.0], center = true);
                    translate([pcb_offset_x, y_sign * (inner_w/2 - 0.1), bottom_t + pilaster_h/2])
                        cube([5.0, 0.2, pilaster_h], center = true);
                }
            }

            // 4. Wall-anchored 45-degree PCB support corbels (leaves entire 100x61mm floor open for 87.5x51mm Li-Po battery)
            for (x = [-pcb_hole_dx/2, pcb_hole_dx/2])
                for (y_sign = [-1, 1]) {
                    boss_x = x + pcb_offset_x;
                    boss_y = y_sign * (pcb_hole_dy / 2);
                    wall_y = y_sign * (inner_w / 2 - 2.2);

                    // Lower wall-hugging anchor strip (outside 60mm battery tray width)
                    translate([boss_x, wall_y, bottom_t + 1.5])
                        cube([9.0, 5.6, 3.0], center = true);

                    // Printable ~45-degree overhang ramp from wall strip (z=3..11.5) to PCB boss cylinder (z=11.5..18)
                    hull() {
                        translate([boss_x, wall_y, bottom_t + 3.0])
                            cube([9.0, 5.6, 0.1], center = true);
                        translate([boss_x, boss_y, bottom_t + pcb_z - 6.5])
                            cylinder(d = 9.0, h = 6.5);
                        translate([boss_x, wall_y, bottom_t + pcb_z - 3.25])
                            cube([9.0, 5.6, 6.5], center = true);
                    }
                }

            // 5. Unobstructed floor retention frame for Akyga AKY0156 (87.5x51x5.2mm) battery + foam
            translate([pcb_offset_x, 0, bottom_t + 2.25])
                difference() {
                    cube([96, 60, 4.5], center = true);
                    cube([92, 56, 6.0], center = true);
                }

            // 6. External heavy-duty +-Y mounting ears with gusset ribs (100mm pitch matching sensor bracket)
            for (y_sign = [-1, 1]) {
                ear_y = y_sign * (enclosure_mount_pitch / 2);
                wall_outer_y = y_sign * (outer_w / 2);

                // Base mounting flange (spans X = -17..+9mm to accommodate keyhole slot + gussets)
                hull() {
                    for (x_end = [-8.0, 0.0])
                        translate([x_end, ear_y, 0])
                            cylinder(d = 18.0, h = 5.8);
                    translate([-4.0, wall_outer_y - y_sign * 2.0, 2.9])
                        cube([26.0, 4.0, 5.8], center = true);
                }

                // Pair of 45-degree triangular stiffening gussets tying flange into +-Y enclosure walls (Z = 0..14mm)
                for (gx = [-15.0, 7.0])
                    hull() {
                        translate([gx, (ear_y + wall_outer_y)/2, 2.9])
                            cube([3.6, abs(ear_y - wall_outer_y) + 6.0, 5.8], center = true);
                        translate([gx, wall_outer_y - y_sign * 1.0, 7.0])
                            cube([3.6, 2.0, 14.0], center = true);
                    }
            }
        }

        // 0. Keyhole slots + locking detent counterbores in external +-Y mounting ears
        for (y_sign = [-1, 1]) {
            ear_y = y_sign * (enclosure_mount_pitch / 2);

            // Wide entry hole at X = -8.0mm (lets M5 screw head up to 10.0mm pass through)
            translate([-8.0, ear_y, -1.0])
                cylinder(d = 10.4, h = 8.0);

            // Narrow 5.4mm M5 shaft slot sliding from X = -8.0mm to X = 0.0mm (locked position)
            hull() {
                translate([-8.0, ear_y, -1.0])
                    cylinder(d = 5.4, h = 8.0);
                translate([0.0, ear_y, -1.0])
                    cylinder(d = 5.4, h = 8.0);
            }

            // Upper slide track above Z = 5.0mm for screw head / washer clearance during slide
            hull() {
                translate([-8.0, ear_y, 5.0])
                    cylinder(d = 11.0, h = 15.0);
                translate([0.0, ear_y, 5.0])
                    cylinder(d = 11.0, h = 15.0);
            }

            // 0.8mm deep circular locking detent pocket at X = 0.0mm (Z = 4.2mm) so box locks against sliding back
            translate([0.0, ear_y, 4.2])
                cylinder(d = 11.0, h = 15.0);
        }

        // A. Top-rim O-ring gasket groove (prints facing UP for clean sealing floor)
        translate([0, 0, outer_h - 1.6])
            difference() {
                rbox(oring_center_l + oring_d, oring_center_w + oring_d, 2.0, oring_center_r + oring_d/2);
                translate([0, 0, -0.5])
                    rbox(oring_center_l - oring_d, oring_center_w - oring_d, 3.0, oring_center_r - oring_d/2);
            }

        // B. Corner heat-set insert holes
        for (x = [-inner_l/2 + boss_offset, inner_l/2 - boss_offset])
            for (y = [-inner_w/2 + boss_offset, inner_w/2 - boss_offset])
                translate([x, y, outer_h - insert_depth])
                    cylinder(d = insert_d, h = insert_depth + 1);

        // C. PCB heat-set insert holes (fully encased in top 7mm cylinder of wall corbels)
        for (x = [-pcb_hole_dx/2, pcb_hole_dx/2])
            for (y = [-pcb_hole_dy/2, pcb_hole_dy/2])
                translate([x + pcb_offset_x, y, bottom_t + pcb_z - insert_depth])
                    cylinder(d = insert_d, h = insert_depth + 1);

        // D. M12 cable gland hole + inner locknut wrench recess (+X wall, centered at Y=0 when single hole)
        m12_y_pos = include_sma_hole ? -12.0 : 0.0;
        translate([inner_l/2 - 2, m12_y_pos, bottom_t + 30])
            rotate([0, 90, 0]) {
                cylinder(d = m12_d, h = wall + 4);
                cylinder(d = 21.0, h = 2.0 + max(0, wall - m12_wall_t));
            }

        // E. Optional SMA bulkhead hole + dynamic inner wrench recess (+X wall)
        if (include_sma_hole) {
            translate([inner_l/2 - 2, 18, bottom_t + 34])
                rotate([0, 90, 0]) {
                    cylinder(d = sma_d, h = wall + 4);
                    cylinder(d = 14.5, h = 2.0 + max(0, wall - sma_wall_t));
                }
        }
    }
}

module enclosure_lid() {
    oring_center_l = inner_l + wall;
    oring_center_w = inner_w + wall;
    oring_center_r = inner_r + wall / 2;

    lip_outer_l = inner_l - 2 * lip_clearance;
    lip_outer_w = inner_w - 2 * lip_clearance;
    lip_r = max(0.8, inner_r - lip_clearance);
    lip_thick = 3.0;

    // 0.60mm per-side clearance on outer drip skirt so it slips over the box top rim without binding
    skirt_inner_l = outer_l + 1.2;
    skirt_inner_w = outer_w + 1.2;
    skirt_outer_l = outer_l + 3.6;
    skirt_outer_w = outer_w + 3.6;

    difference() {
        union() {
            // 1. Structural lid base plate (height = lid_t so inner ceiling at z = lid_t is flat)
            rbox_chamfer_bottom(skirt_outer_l, skirt_outer_w, lid_t, outer_r + 1.8, 1.2);

            // 2. Outer perimeter drip-skirt ring overhanging top 2mm of enclosure walls
            translate([0, 0, lid_t - 0.01])
                difference() {
                    rbox(skirt_outer_l, skirt_outer_w, 2.01, outer_r + 1.8);
                    translate([0, 0, -0.5])
                        rbox(skirt_inner_l, skirt_inner_w, 3.0, outer_r + 0.6);
                }

            // 3. Inner shear-alignment lip + internal cross-rib grid for step resistance
            translate([0, 0, lid_t])
                difference() {
                    union() {
                        // Perimeter alignment lip
                        difference() {
                            rbox(lip_outer_l, lip_outer_w, lid_rib_h, lip_r);
                            translate([0, 0, -0.5])
                                rbox(lip_outer_l - 2 * lip_thick, lip_outer_w - 2 * lip_thick, lid_rib_h + 1, max(0.5, lip_r - lip_thick));
                        }
                        // Internal load-bearing stiffening lattice
                        intersection() {
                            rbox(lip_outer_l - 1, lip_outer_w - 1, lid_rib_h, lip_r);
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

                    // Generous cutouts (boss_d + 1.8mm = 0.9mm radial clearance) around the 4 corner bosses
                    for (x = [-inner_l/2 + boss_offset, inner_l/2 - boss_offset])
                        for (y = [-inner_w/2 + boss_offset, inner_w/2 - boss_offset])
                            translate([x, y, -0.5])
                                cylinder(d = boss_d + 1.8, h = lid_rib_h + 1);
                }

            // 4. Exposed O-ring compression tongue (presses into top-rim groove of box)
            translate([0, 0, lid_t])
                difference() {
                    rbox(oring_center_l + oring_d - 0.5, oring_center_w + oring_d - 0.5, 0.9, oring_center_r + (oring_d - 0.5)/2);
                    translate([0, 0, -0.5])
                        rbox(oring_center_l - oring_d + 0.5, oring_center_w - oring_d + 0.5, 2.0, oring_center_r - (oring_d - 0.5)/2);
                }
        }

        // M3 mounting holes with support-free sequential bridging counterbores
        for (x = [-inner_l/2 + boss_offset, inner_l/2 - boss_offset])
            for (y = [-inner_w/2 + boss_offset, inner_w/2 - boss_offset]) {
                // Counterbore for M3 socket cap + sealing washer
                translate([x, y, -0.1])
                    cylinder(d = 7.0, h = 2.3);
                // 1st sacrificial bridge stage (lets A1 bridge cleanly without supports)
                translate([x, y, 2.15])
                    cube([7.0, 3.5, 0.3], center = true);
                // 2nd sacrificial bridge stage
                translate([x, y, 2.40])
                    cube([3.5, 3.5, 0.3], center = true);
                // Through-hole for M3 screw shaft
                translate([x, y, 2.45])
                    cylinder(d = 3.5, h = lid_t + 5);
            }
    }
}

// Helper: Outer contour of the sealed SEN0311 collar + enclosed ear bays
module sen0311_collar_outer(h_val, expand = 0.0) {
    collar_outer_l = sensor_body_l + 8.0 + 2 * expand; // 71.9mm
    collar_outer_w = sensor_body_w + 8.0 + 2 * expand; // 38.3mm
    ear_outer_l = sensor_ear_span + 6.0 + 2 * expand;  // 91.2mm (encloses 84.2mm ears completely)
    ear_outer_w = sensor_ear_w + 7.2 + 2 * expand;     // 21.8mm

    union() {
        rbox(collar_outer_l, collar_outer_w, h_val, 4.5 + expand);
        rbox(ear_outer_l, ear_outer_w, h_val, 4.0 + expand);
    }
}

// Bottom/Front half of the H2S/waterproof sensor sandwich (mounts sensor & bolts to concrete lid)
module sen0311_bracket() {
    collar_outer_w = sensor_body_w + 8.0;

    difference() {
        union() {
            // 1. Reinforced baseplate (6.4mm thick to house 4.2mm rubber bezel counterbores + 2.2mm horn lip)
            rbox(plate_l, plate_w, bracket_base_h, 5.0);

            // 2. Fully-enclosed sensor body + ear protective housing (13.6mm deep above pocket floor, Z = 6.4..20.0mm)
            translate([0, 0, bracket_base_h])
                sen0311_collar_outer(sensor_box_h, 0.0);

            // 3. Outer M5 concrete-anchor standoffs at 110.0mm pitch (clears 360-deg back cover skirt completely)
            for (x = [-standoff_pitch/2, standoff_pitch/2])
                translate([x, 0, 0]) {
                    cylinder(d = 13.0, h = standoff_h);
                    translate([0, 0, bracket_base_h])
                        cylinder(d1 = 15.6, d2 = 13.0, h = 4.5);
                }
        }

        // A. Sensor rectangular body pocket (63.9 x 30.3mm, starting at Z = 6.4mm)
        translate([0, 0, bracket_base_h])
            rbox(sensor_body_l, sensor_body_w, sensor_box_h + 2.0, 2.0);

        // B. Internal enclosed pockets for the 84.2mm mounting ears above Z = 6.4 + 9.2 = 15.6mm
        //    (Surrounded by solid outer walls on +-X and +-Y so water/H2S cannot enter around the ears!)
        translate([0, 0, bracket_base_h + sensor_ear_step_h])
            rbox(sensor_ear_span, sensor_ear_w, sensor_box_h - sensor_ear_step_h + 2.0, 2.0);

        // C. Calibrated +Y cable strain-relief exit (from IMG_0845/0846/0847: 9.9mm wide x 3.2mm deep boss + 14.5mm boot):
        //    - Full-depth internal pocket (11.0mm wide x 3.7mm deep down to Z = 6.4mm pocket floor) so the 9.9x3.2mm rectangular boss seats flush
        //    - Deep outer U-slot (11.0mm wide, down to Z = 7.8mm = 11.2mm below top rim) so the rubber boot never bottoms out early
        translate([-cable_boss_w/2, sensor_body_w/2 - 1.0, bracket_base_h])
            cube([cable_boss_w, cable_boss_protrusion + 1.0, sensor_box_h + 2.0]);
        translate([-cable_boss_w/2, sensor_body_w/2, bracket_base_h + 1.4])
            cube([cable_boss_w, 8.0, sensor_box_h + 2.0]);

        // D. Continuous 360-deg perimeter sealant / gasket groove on top rim of collar (Z = 19.0mm, 1.4mm wide x 1.2mm deep)
        translate([0, 0, bracket_base_h + sensor_box_h - 1.2])
            difference() {
                sen0311_collar_outer(2.0, -1.2);
                translate([0, 0, -0.5])
                    sen0311_collar_outer(3.0, -2.6);
            }

        // E. Stepped ultrasonic transducer holes (34.25mm center pitch)
        //    - Z = 0..6.4mm: 18.4mm through-hole for 17.55mm black transducer tips
        //    - Z = 2.2..6.4mm: 23.6mm counterbore (4.2mm deep) that compresses the 4.4mm rubber bezel by 0.2mm for an H2S/watertight front seal
        for (x = [-horn_spacing/2, horn_spacing/2]) {
            translate([x, 0, -1.0])
                cylinder(d = horn_d, h = bracket_base_h + 2.0);
            translate([x, 0, bracket_base_h - bezel_depth])
                cylinder(d = bezel_d, h = bezel_depth + 1.0);
        }

        // F. M3 heat-set insert holes (JUS-22039) at calibrated 72.6mm ear pitch
        for (x = [-sensor_ear_pitch/2, sensor_ear_pitch/2])
            translate([x, 0, bracket_base_h + sensor_ear_step_h - insert_depth])
                cylinder(d = insert_d, h = insert_depth + 1.0);

        // G. M5 concrete mounting bolt through-holes at 110.0mm pitch
        for (x = [-standoff_pitch/2, standoff_pitch/2])
            translate([x, 0, -1.0])
                cylinder(d = 5.3, h = standoff_h + 2.0);
    }
}

// Top/Back half of the H2S/waterproof sensor sandwich (unbroken 360-deg overlapping drip skirt + sealing tongue + cable dam + ear clamping pads)
module sen0311_back_cover() {
    collar_outer_w = sensor_body_w + 8.0;
    skirt_clear = 0.45; // 0.45mm per-side clearance around enclosed collar+ear housing
    skirt_wall = 2.0;
    skirt_h = 2.2;
    ear_plug_h = 0.6;   // Presses onto the top of the ~3.0mm sensor mounting ears inside the enclosed ear pockets

    difference() {
        union() {
            // 1. Main protective back plate + unbroken 360-deg outer overlapping drip skirt
            sen0311_collar_outer(back_cover_t, skirt_clear + skirt_wall);
            translate([0, 0, back_cover_t - 0.01])
                difference() {
                    sen0311_collar_outer(skirt_h + 0.01, skirt_clear + skirt_wall);
                    translate([0, 0, -0.5])
                        sen0311_collar_outer(skirt_h + 1.0, skirt_clear);
                }

            // 2. Continuous perimeter sealing tongue (0.7mm tall) that presses into the top-rim sealant groove of sen0311_bracket
            translate([0, 0, back_cover_t - 0.01])
                difference() {
                    sen0311_collar_outer(0.71, -1.45);
                    translate([0, 0, -0.5])
                        sen0311_collar_outer(1.8, -2.35);
                }

            // 3. Internal ear-clamping pads (press down onto the sensor's mounting ears inside the enclosed ear pockets)
            for (x = [-sensor_ear_pitch/2, sensor_ear_pitch/2])
                translate([x, 0, back_cover_t - 0.01])
                    cylinder(d = 10.5, h = ear_plug_h + 0.01);
        }

        // A. Shallow 0.4mm relief pocket over sensor body back so clamping force focuses on ears, rubber bezels & rim seal
        translate([0, 0, back_cover_t - 0.4])
            rbox(sensor_body_l - 1.5, sensor_body_w - 1.5, 1.5, 1.5);

        // B. Slotted M3 screw through-holes (72.6mm nominal pitch +-0.8mm tolerance) + counterbores
        for (x = [-sensor_ear_pitch/2, sensor_ear_pitch/2]) {
            hull() {
                for (dx = [-0.8, 0.8])
                    translate([x + dx, 0, -0.1])
                        cylinder(d = 6.6, h = 1.6);
            }
            // Support-free bridge stage
            translate([x, 0, 1.45])
                cube([8.2, 3.5, 0.3], center = true);
            hull() {
                for (dx = [-0.8, 0.8])
                    translate([x + dx, 0, -1.0])
                        cylinder(d = 3.5, h = back_cover_t + ear_plug_h + 2.0);
            }
        }

        // C. Calibrated +Y cable boss & boot relief channel (from IMG_0845/0846/0847: 9.9mm wide x 3.2mm deep boss + 14.5mm boot):
        //    - Cuts away the 0.7mm sealing tongue and +Y skirt across 11.4mm width, recessed 0.8mm into cover underside (z = 3.0mm)
        //    - Adds an upward cable-bend bevel at the outer +Y edge so the 14.5mm boot can flex toward the concrete lid hole
        translate([-(cable_boss_w + 0.4)/2, sensor_body_w/2 - 2.0, back_cover_t - 0.8])
            cube([cable_boss_w + 0.4, 12.0, skirt_h + 2.0]);
        hull() {
            translate([0, collar_outer_w/2, back_cover_t - 0.7])
                cube([cable_boss_w + 0.4, 0.2, 0.2], center = true);
            translate([0, collar_outer_w/2 + skirt_clear + skirt_wall + 0.5, back_cover_t - 1.4])
                cube([cable_boss_w + 0.4, 0.2, 1.6], center = true);
        }
    }
}

// Optional printable TPU gasket if not using standard 2.4mm O-ring cord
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

// Layout controller for MakerWorld Parametric Model Maker & Bambu Lab A1 (256x256mm)
if (part_to_render == "all") {
    translate([-22, -55, 0]) main_enclosure();
    translate([-22, 55, 0]) enclosure_lid();
    translate([68, -46, 0]) rotate([0, 0, 90]) sen0311_bracket();
    translate([68, 72, 0]) rotate([0, 0, 90]) sen0311_back_cover();
} else if (part_to_render == "enclosure") {
    main_enclosure();
} else if (part_to_render == "lid") {
    enclosure_lid();
} else if (part_to_render == "bracket") {
    sen0311_bracket();
} else if (part_to_render == "back_cover") {
    sen0311_back_cover();
} else if (part_to_render == "gasket") {
    printable_tpu_gasket();
}
