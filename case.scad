/* [Render Selection] */
// Choose which part to generate in Parametric Model Maker
part_to_render = "all"; // [all:All Parts (Print Plate), enclosure:Main Enclosure, lid:Heavy-Duty Lid, shield:Solar & UV Canopy, bracket:SEN0311 Front Bracket, back_cover:SEN0311 Back Cover, cable_armor:Mechanical Center-Reach C-Clamp Hanger Kit, gasket:Printable TPU Gasket]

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
// Solar & UV canopy roof thickness
shield_t = 3.2;
// Convective air gap between enclosure_lid top surface and solar_shield roof underside
shield_air_gap = 8.0;
// Solar shield side-wall overhang (-X, -Y, +Y) and extended +X porch overhang over the M12 cable gland
shield_overhang = 8.0;
shield_gland_overhang = 24.0;
// Vertical drop of the 4-wall solar shroud below the top of enclosure_lid (shades all 4 side walls down to the Li-Po battery bay)
shield_side_drop = 50.0;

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
// Flush 24.5mm standoff height (reduced by 3.5mm from 28.0mm based on measured ~3.7mm overhang, leaving 0.2mm clearance behind back_cover)
standoff_h = 24.5;
// Concrete septic lid thickness for the Over-the-Edge C-Clamp Hanger (measured ~55-60mm)
lid_thickness = 58.0;
// Nominal radius from concrete lid outer edge to the center of the lid (~300mm for a 60cm lid; adjustable +-15mm via bolt holes)
lid_center_reach = 300.0;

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

// 5-Sided Ventilated "Solar Chimney" Bell Shroud (mounts on top of enclosure_lid via the 4 existing corner M3 screws)
// Shades 100% of the top lid AND all 4 vertical side walls down to the Li-Po battery bay + encloses the +X M12 cable gland
// Creates an 8.0mm roof air gap + 6.8mm vertical side-wall air channels with bottom cool-air intakes and top hot-air exhaust louvers
module solar_shield() {
    skirt_outer_l = outer_l + 3.6;
    skirt_outer_w = outer_w + 3.6;
    shield_l = skirt_outer_l + shield_overhang + shield_gland_overhang;
    shield_w = skirt_outer_w + 2 * shield_overhang;
    shield_cx = (shield_gland_overhang - shield_overhang) / 2;
    shield_r = outer_r + 4.0;
    shroud_wall = 3.0;
    shroud_h = shield_air_gap + shield_side_drop; // 8.0mm roof air gap + 50.0mm side-wall drop = 58.0mm shroud wall height

    difference() {
        union() {
            // 1. Crowned/chamfered sun-reflecting roof plate (prints flat on build plate at z = 0..shield_t)
            translate([shield_cx, 0, 0])
                rbox_chamfer_bottom(shield_l, shield_w, shield_t, shield_r, 1.2);

            // 2. Full-height 4-sided outer solar-chimney shroud walls + +X M12 cable gland porch (z = shield_t .. shield_t + shroud_h)
            translate([shield_cx, 0, shield_t - 0.01])
                difference() {
                    rbox(shield_l, shield_w, shroud_h + 0.01, shield_r);
                    translate([0, 0, -0.5])
                        rbox(shield_l - 2 * shroud_wall, shield_w - 2 * shroud_wall, shroud_h + 1.0, max(1.0, shield_r - shroud_wall));
                }

            // 3. Underside roof stiffening ribs (2.6mm tall, leaving 5.4mm unobstructed cross-wind air channel above lid)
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

            // 4. Four corner convective-gap standoff pillars (8.0mm tall) + self-centering pilot rings for lid counterbores
            for (x = [-inner_l/2 + boss_offset, inner_l/2 - boss_offset])
                for (y = [-inner_w/2 + boss_offset, inner_w/2 - boss_offset])
                    translate([x, y, shield_t - 0.01]) {
                        // Flared root for shear strength
                        cylinder(d1 = 15.0, d2 = 12.0, h = 2.5);
                        // Main 8.0mm air-gap spacer column (rests on flat top of enclosure_lid around counterbore)
                        cylinder(d = 12.0, h = shield_air_gap + 0.01);
                        // Self-centering pilot boss (indexes into the d=7.0mm counterbore on top of enclosure_lid)
                        translate([0, 0, shield_air_gap])
                            cylinder(d = 6.5, h = 1.4);
                    }
        }

        // A. Top perimeter hot-air exhaust louvers (at the 8.0mm roof air gap above enclosure_lid, z = shield_t + 2.5..7.5mm)
        //    Short 9mm horizontal bridge with rounded d=5.0mm ends prints 100% support-free and flushes rising chimney air!
        for (x = [-36, 0, 36])
            translate([x, 0, shield_t + 5.0])
                rotate([90, 0, 0])
                    hull() {
                        for (dx = [-4.5, 4.5])
                            translate([dx, 0, 0])
                                cylinder(d = 5.0, h = shield_w + 10, center = true);
                    }
        for (y = [-20, 20])
            translate([shield_cx, y, shield_t + 5.0])
                rotate([0, 90, 0])
                    hull() {
                        for (dy = [-4.5, 4.5])
                            translate([0, dy, 0])
                                cylinder(d = 5.0, h = shield_l + 10, center = true);
                    }

        // B. Bottom rim U-arch cutouts on +-Y walls to clear the +-Y keyhole mounting ears & gussets (X = -4.0 +- 17mm)
        //    Opens at the top of the print (z = shield_t + shroud_h) so there is zero overhang!
        hull() {
            for (dx = [-12.0, 12.0])
                translate([-4.0 + dx, 0, shield_t + shroud_h - 6.0])
                    rotate([90, 0, 0])
                        cylinder(d = 10.0, h = shield_w + 10, center = true);
            for (dx = [-12.0, 12.0])
                translate([-4.0 + dx, 0, shield_t + shroud_h + 5.0])
                    rotate([90, 0, 0])
                        cylinder(d = 10.0, h = shield_w + 10, center = true);
        }

        // C. Bottom cool-air intake arches on +-Y (front/back corners) and -X wall (feeds cool air into the solar chimney)
        for (x_in = [-44.0, 44.0])
            hull() {
                translate([x_in, 0, shield_t + shroud_h - 2.0])
                    rotate([90, 0, 0])
                        cylinder(d = 12.0, h = shield_w + 10, center = true);
                translate([x_in, 0, shield_t + shroud_h + 6.0])
                    rotate([90, 0, 0])
                        cylinder(d = 12.0, h = shield_w + 10, center = true);
            }
        for (y_in = [-20.0, 20.0])
            hull() {
                translate([-shield_l/2 + shield_cx, y_in, shield_t + shroud_h - 2.0])
                    rotate([0, 90, 0])
                        cylinder(d = 12.0, h = 20.0, center = true);
                translate([-shield_l/2 + shield_cx, y_in, shield_t + shroud_h + 6.0])
                    rotate([0, 90, 0])
                        cylinder(d = 12.0, h = 20.0, center = true);
            }

        // D. U-arch cable-entry & M12 gland access window on the +X porch wall
        //    (Aligned with the M12 cable gland center at z = shield_t + shield_air_gap + 27.0 = 38.2mm!)
        hull() {
            for (dy = [-12.0, 12.0])
                translate([shield_l/2 + shield_cx, dy, shield_t + shield_air_gap + 18.0])
                    rotate([0, 90, 0])
                        cylinder(d = 12.0, h = 20.0, center = true);
            for (dy = [-12.0, 12.0])
                translate([shield_l/2 + shield_cx, dy, shield_t + shroud_h + 6.0])
                    rotate([0, 90, 0])
                        cylinder(d = 12.0, h = 20.0, center = true);
        }

        // E. Corner M3 mounting through-holes with support-free sequential bridging counterbores
        for (x = [-inner_l/2 + boss_offset, inner_l/2 - boss_offset])
            for (y = [-inner_w/2 + boss_offset, inner_w/2 - boss_offset]) {
                // Outer counterbore for M3 screw head + washer
                translate([x, y, -0.1])
                    cylinder(d = 7.0, h = 1.8);
                // 1st sacrificial bridge stage
                translate([x, y, 1.65])
                    cube([7.0, 3.5, 0.3], center = true);
                // 2nd sacrificial bridge stage
                translate([x, y, 1.90])
                    cube([3.5, 3.5, 0.3], center = true);
                // M3 screw shaft through-hole (passes through roof, 8mm spacer column, and pilot boss)
                translate([x, y, 1.95])
                    cylinder(d = 3.5, h = shield_t + shield_air_gap + 5.0);
            }
    }
}

// Clip-On Concrete Lid Leveling C-Skid (2x included on the "cable_armor" plate for 3-point tripod leveling at +-120 deg)
// Exact same 9.0mm bottom skid thickness and 60.0mm C-jaw as Segment 1 so the concrete lid sits 100% level on 3 printed PETG skids
// and glides smoothly across the brick/mortar rim when sliding the lid open/closed (zero external rubber pads or mortar cutting!).
module lid_leveling_skid() {
    skid_w = 24.0;       // Width of C-skid (printed as Z height on build plate so perimeters wrap continuously around C-bends)
    jaw_gap = lid_thickness + 2.0; // 60.0mm jaw opening
    wall_t = 9.0;        // Exact same 9.0mm bottom skid thickness as Segment 1!
    top_l = 40.0;        // Top clamping leg length
    bot_l = 75.0;        // Bottom mortar-bearing skid runner length
    m5_nut_d = 9.4;

    difference() {
        // 1. Main C-skid outer block with beveled sled runner tip
        difference() {
            translate([0, (bot_l - wall_t)/2, 0])
                rbox(jaw_gap + 2 * wall_t, bot_l + wall_t, skid_w, 4.0);

            // Cut out the 60.0mm concrete lid jaw space (X = -30..+30mm, Y = 0..+40mm)
            translate([0, top_l/2 + 0.1, -1.0])
                rbox(jaw_gap, top_l + 0.2, skid_w + 2.0, 1.5);

            // Cut away open region above Top Leg (X < 0, Y > top_l)
            translate([-(jaw_gap/2 + wall_t)/2 - 0.1, top_l + (bot_l - top_l)/2 + 1.0, skid_w/2])
                cube([jaw_gap/2 + wall_t + 2.0, bot_l - top_l + 2.0, skid_w + 2.0], center = true);

            // Trim interior side of Bottom Skid above Y = top_l so Bottom Skid stays exactly 9.0mm thick (X = +30..+39.0mm)
            translate([-wall_t/2, top_l + (bot_l - top_l)/2 + 1.0, skid_w/2])
                cube([jaw_gap + wall_t, bot_l - top_l + 2.0, skid_w + 2.0], center = true);

            // 45-degree sled-runner bevel on inner leading edge of Bottom Skid (Y = bot_l - 6..bot_l) for smooth sliding over mortar
            translate([jaw_gap/2 + wall_t, bot_l, skid_w/2])
                rotate([0, 0, 45])
                    cube([8.0, 8.0, skid_w + 2.0], center = true);
        }

        // 2. Top M5 clamping bolt hole + captive M5 hex nut pocket with 45-deg self-supporting entry chamfer
        translate([-(jaw_gap/2 + wall_t/2), 22.0, skid_w/2])
            rotate([0, 90, 0]) {
                cylinder(d = 5.4, h = wall_t + 4.0, center = true);
                translate([0, 0, wall_t/2 - 4.0])
                    cylinder(d = m5_nut_d, h = 4.5, $fn = 6);
                translate([0, 0, wall_t/2 - 5.8])
                    cylinder(d1 = 5.4, d2 = m5_nut_d, h = 1.9, $fn = 6);
            }
    }
}

// 5-Piece All-Printed Mechanical Over-the-Edge Center-Reach C-Clamp Hanger & 3-Point C-Skid Kit (part_to_render = "cable_armor")
// Suspends sen0311_bracket at the EXACT CENTER of the lid (~300mm from outer edge), mounts main_enclosure on top,
// and supports the concrete lid level on 3 printed 9.0mm C-skids with ZERO glue, ZERO drilling, and ZERO external pads!
// All 5 pieces fit on a single 256x256mm Bambu Lab A1 build plate and print 100% support-free with ZERO floating cantilevers.
module lid_edge_armor() {
    cable_slot_w = 5.5;  // Clearance for 4.0mm SEN0311 cable
    arm_w = 34.0;        // Width of Segment 1 C-clamp arm (printed as Z height on build plate so perimeters wrap continuously around C-bends!)
    jaw_gap = lid_thickness + 2.0; // 60.0mm opening slips over 55-60mm concrete lid and pinches tight with M5 clamping bolts
    top_leg_l = 65.0;    // Reach onto TOP of concrete lid (bolts to Segment 3 Top Enclosure Crossbar + clamps concrete)
    bot_leg_l = 165.0;   // Reach of Segment 1 UNDER the concrete lid (0..115mm crosses brick rim; 115..165mm forms splice socket inside open hole)
    wall_t = 9.0;        // Structural wall thickness of C-hook spine and 9.0mm load-bearing bottom skid
    ledge_h = 11.0;      // Solid build-plate-anchored lower support ledge for Segment 2 (Z = 0..11.0mm -> zero upper overhanging cheek!)
    tenon_w = 22.5;      // Width of Segment 2 telescoping rail (seats on Z = 11.0mm ledge up to Z = 33.5mm)
    m5_nut_d = 9.4;      // DIN 934 M5 hex nut pocket

    // =========================================================================
    // SEGMENT 1 (Left of Build Plate): Over-the-Edge C-Clamp + Load-Bearing Under-Lid Skid Arm
    // Prints lying on its side (Z = 0..34mm). Both the cable channel (Z = 28.5..34mm) and tenon seat (Z = 11..34mm)
    // open all the way to the top surface Z = 34.0mm so there are ZERO overhanging roofs or floating cantilevers!
    // =========================================================================
    translate([-85, -38, 0])
        difference() {
            union() {
                // 1. Main C-hook profile (Top Leg + 58mm Vertical Spine + 165mm Under-Lid Arm)
                difference() {
                    translate([0, (bot_leg_l - wall_t)/2, 0])
                        rbox(jaw_gap + 2 * wall_t, bot_leg_l + wall_t, arm_w, 4.0);

                    // Cut out the concrete lid jaw space (X = -30..+30mm, Y = 0..+65mm)
                    translate([0, top_leg_l/2 + 0.1, -1.0])
                        rbox(jaw_gap, top_leg_l + 0.2, arm_w + 2.0, 1.5);

                    // Cut away the open region above the Top Leg (X < 0, Y > top_leg_l)
                    translate([-(jaw_gap/2 + wall_t)/2 - 0.1, top_leg_l + (bot_leg_l - top_leg_l)/2 + 1.0, arm_w/2])
                        cube([jaw_gap/2 + wall_t + 2.0, bot_leg_l - top_leg_l + 2.0, arm_w + 2.0], center = true);

                    // Trim interior side of Bottom Arm above Y = top_leg_l so Bottom Arm stays 9.0mm thick (X = +30..+39.0mm) across brick rim
                    translate([-wall_t/2, top_leg_l + (bot_leg_l - top_leg_l)/2 + 1.0, arm_w/2])
                        cube([jaw_gap + wall_t, bot_leg_l - top_leg_l + 2.0, arm_w + 2.0], center = true);
                }

                // 2. Build-plate-anchored lower support ledge at inner end of Bottom Arm (Z = 0..11.0mm, Y = 115..165mm)
                //    Rests directly on Z = 0 build plate with zero upper overhanging cheek, plus 45-deg sled-runner nose!
                hull() {
                    translate([jaw_gap/2 + wall_t + 3.8, 140.0, ledge_h/2])
                        cube([8.0, 50.0, ledge_h], center = true);
                    translate([jaw_gap/2 + wall_t - 0.5, 136.0, ledge_h/2])
                        cube([0.5, 58.0, ledge_h], center = true);
                }
            }

            // A. Top-surface-open armored cable channel (Z = arm_w - cable_slot_w .. arm_w + 1.0 = 28.5..35.0mm)
            //    Because it opens to the top of the print (Z = 34.0mm), no roof is printed over it -> ZERO overhang or cantilever!
            translate([0, (bot_leg_l + 20.0)/2 - 4.4, arm_w - cable_slot_w])
                rbox(jaw_gap + 8.8, bot_leg_l + 20.0, cable_slot_w + 1.0, 4.0);
            // Smooth top-edge ramp through the Bottom Arm wall at the splice socket (Y = 112..166mm, Z = 28.5..35.0mm)
            hull() {
                translate([jaw_gap/2 + 2.2, 112.0, arm_w - cable_slot_w/2 + 0.5])
                    cube([4.4, 2.0, cable_slot_w + 1.0], center = true);
                translate([jaw_gap/2 + wall_t - 1.5, 122.0, arm_w - cable_slot_w/2 + 0.5])
                    cube([6.0, 2.0, cable_slot_w + 1.0], center = true);
                translate([jaw_gap/2 + wall_t - 1.5, bot_leg_l + 1.0, arm_w - cable_slot_w/2 + 0.5])
                    cube([6.0, 2.0, cable_slot_w + 1.0], center = true);
            }

            // B. Four M5 bolt holes + captive M5 hex nut traps with 45-deg conical entry chamfers on Top Leg
            for (y_clamp = [24.0, 50.0])
                for (z_clamp = [6.5, arm_w - 11.5]) {
                    translate([-(jaw_gap/2 + wall_t/2), y_clamp, z_clamp])
                        rotate([0, 90, 0]) {
                            cylinder(d = 5.4, h = wall_t + 4.0, center = true);
                            translate([0, 0, wall_t/2 - 4.0])
                                cylinder(d = m5_nut_d, h = 4.5, $fn = 6);
                            translate([0, 0, wall_t/2 - 5.8])
                                cylinder(d1 = 5.4, d2 = m5_nut_d, h = 1.9, $fn = 6);
                        }
                }

            // C. Two M5 splice bolt holes + captive M5 hex nut traps with 45-deg conical entry chamfers (Y = 132mm & 152mm, Z = 18.5mm)
            for (y_splice = [132.0, 152.0])
                translate([jaw_gap/2 + wall_t/2, y_splice, ledge_h + 7.5])
                    rotate([0, 90, 0]) {
                        cylinder(d = 5.4, h = wall_t + 4.0, center = true);
                        translate([0, 0, -wall_t/2 - 0.1])
                            cylinder(d = m5_nut_d, h = 4.2, $fn = 6);
                        translate([0, 0, -wall_t/2 + 4.0])
                            cylinder(d1 = m5_nut_d, d2 = 5.4, h = 1.9, $fn = 6);
                    }
        }

    // =========================================================================
    // SEGMENT 2 (Right of Build Plate): Telescoping Center-Reach Extension T-Bar (Reaches R = 260..325mm Center of Lid)
    // Prints flat on build plate (Z = 0..10mm) with 100% flat Z = 0 base and all channels/pockets on top -> ZERO cantilevers!
    // =========================================================================
    ext_l = lid_center_reach - 105.0; // 195.0mm total length (115mm telescoping rail + 80mm flared neck & crossbar)

    translate([53, 26, 0])
        difference() {
            union() {
                // 1. Long 115mm telescoping slide rail (22.5mm wide x 8.0mm thick along full length; rests on Segment 1's Z = 11.0mm ledge!)
                rbox(tenon_w, ext_l, 8.0, 2.0);

                // 2. Flared 30.0mm wide x 10.0mm thick neck near the sensor crossbar (starts at Y = -ext_l/2 + 115mm, leaving 115mm of unobstructed slide rail!)
                hull() {
                    translate([0, -ext_l/2 + 115.0, 0])
                        rbox(tenon_w, 4.0, 8.0, 2.0);
                    translate([0, ext_l/2 - 36.0, 0])
                        rbox(30.0, 40.0, 10.0, 3.0);
                }

                // 3. Sensor-mounting crossbar at exact center of lid (Y = +ext_l/2 - 16mm, 134mm wide x 10.0mm thick for 110.0mm M5 pitch)
                translate([0, ext_l/2 - 16.0, 0])
                    rbox_chamfer_bottom(standoff_pitch + 24.0, 32.0, 10.0, 5.0, 0.8);
            }

            // A1. Full 4.4mm-deep top cable channel along the 115mm telescoping rail (Z = 3.6..8.5mm, in lane X = +6.0mm matching Segment 1's Z = 28.5..34mm!)
            translate([6.0, -ext_l/2 + 60.0, 6.0])
                cube([cable_slot_w, 124.0, 4.8], center = true);
            // A2. Smooth ramp into full 4.5mm-deep top cable channel along the flared 10.0mm neck (Z = 5.5..10.5mm, lane X = +6.0mm)
            hull() {
                translate([6.0, -ext_l/2 + 115.0, 6.0])
                    cube([cable_slot_w, 4.0, 4.8], center = true);
                translate([6.0, -ext_l/2 + 128.0, 7.9])
                    cube([cable_slot_w, 4.0, 4.8], center = true);
                translate([6.0, ext_l/2 - 36.0, 7.9])
                    cube([cable_slot_w, 4.0, 4.8], center = true);
            }
            // A3. Centered pass-through cable entry slot at the sensor crossbar (X = 0.0mm, Y = ext_l/2 - 36..ext_l/2 - 14mm)
            hull() {
                translate([6.0, ext_l/2 - 36.0, 7.9])
                    cube([cable_slot_w, 4.0, 4.8], center = true);
                translate([0, ext_l/2 - 22.0, 5.0])
                    cylinder(d = 8.0, h = 12.0, center = true);
            }

            // B. Continuous 85mm M5 telescoping adjustment slot in lane X = -3.75mm (matches Segment 1 splice bolts at Z = 18.5mm!)
            hull() {
                translate([-3.75, -ext_l/2 + 12.0, -1.0])
                    cylinder(d = 5.4, h = 14.0);
                translate([-3.75, -ext_l/2 + 97.0, -1.0])
                    cylinder(d = 5.4, h = 14.0);
            }

            // C. Captive M5 stainless hex nut traps (on Z = 10mm top side, backed by 5.6mm solid floor) + M5 holes at 110.0mm pitch
            for (x_sen = [-standoff_pitch/2, standoff_pitch/2])
                translate([x_sen, ext_l/2 - 16.0, 0]) {
                    translate([0, 0, -1.0])
                        cylinder(d = 5.4, h = 14.0);
                    translate([0, 0, 10.0 - 4.4])
                        cylinder(d = m5_nut_d, h = 5.0, $fn = 6);
                }
        }

    // =========================================================================
    // SEGMENT 3 (Bottom-Left of Build Plate): Bolt-On Top Enclosure T-Crossbar (100.0mm M5 Keyhole Pitch)
    // Prints with 100% flat Z = 0 base on build plate; cable groove & M5 nut pockets open on TOP (Z = 8.0mm) -> ZERO cantilevers!
    // (Flip upside-down when bolting onto Segment 1's Top Leg so the Z = 8.0mm side faces down against Segment 1!)
    // =========================================================================
    top_bar_l = enclosure_mount_pitch + 26.0; // 126.0mm
    top_bar_w = 34.0;
    top_bar_h = 8.0;
    clamp_dy = 26.0; // 50.0 - 24.0 = 26.0mm (matching Segment 1's Top Leg M5 hole Y spacing)

    translate([-62, -93, 0])
        rotate([0, 0, 180])
            difference() {
                union() {
                    // Main 100mm-pitch crossbar for main_enclosure keyhole screws (at Y = +15mm)
                    translate([0, 15.0, 0])
                        rbox_chamfer_bottom(top_bar_l, top_bar_w, top_bar_h, 5.0, 0.8);
                    // Forward mounting tongue that bolts over Segment 1's Top Leg (Y = -42..+15mm)
                    translate([0, -14.0, 0])
                        rbox_chamfer_bottom(arm_w + 4.0, 58.0, top_bar_h, 4.0, 0.8);
                }

                // 1. Four M5 through-holes on forward tongue matching Segment 1's Top Leg (Z = 6.5 & 22.5mm -> X = -10.5 & +5.5mm)
                for (cx = [-arm_w/2 + 6.5, arm_w/2 - 11.5])
                    for (cy = [-23.0 - clamp_dy/2, -23.0 + clamp_dy/2])
                        translate([cx, cy, -1.0])
                            cylinder(d = 5.4, h = top_bar_h + 2.0);

                // 2. Top-surface cable pass-through groove along the forward tongue (at Z = top_bar_h so Z = 0 is 100% flat on build plate!)
                translate([arm_w/2 - cable_slot_w/2, -14.0, top_bar_h - 1.5])
                    cube([cable_slot_w + 1.0, 65.0, 4.2], center = true);

                // 3. Two captive M5 stainless hex nut pockets + through-holes at 100.0mm pitch (at Y = +15mm) for main_enclosure keyhole screws
                for (x_enc = [-enclosure_mount_pitch/2, enclosure_mount_pitch/2])
                    translate([x_enc, 15.0, 0]) {
                        translate([0, 0, -1.0])
                            cylinder(d = 5.4, h = top_bar_h + 2.0);
                        translate([0, 0, top_bar_h - 4.4])
                            cylinder(d = m5_nut_d, h = 5.0, $fn = 6);
                    }
            }

    // =========================================================================
    // SEGMENTS 4 & 5 (Center Column of Build Plate): 2x Clip-On Lid Leveling C-Skids (+-120 deg around lid)
    // =========================================================================
    translate([-3, 8, 0])
        lid_leveling_skid();
    translate([-3, -80, 0])
        lid_leveling_skid();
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
} else if (part_to_render == "shield") {
    solar_shield();
} else if (part_to_render == "bracket") {
    sen0311_bracket();
} else if (part_to_render == "back_cover") {
    sen0311_back_cover();
} else if (part_to_render == "cable_armor") {
    lid_edge_armor();
} else if (part_to_render == "gasket") {
    printable_tpu_gasket();
}
