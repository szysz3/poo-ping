/*
 * PooPing Gateway Case — Zero-Screw Snap-Fit Desktop Dust Enclosure for Heltec WiFi LoRa 32 V3
 *
 * Designed for 100% support-free PETG/PLA printing on Bambu Lab A1 (~25g, ~35 min):
 *   - Fits Heltec WiFi LoRa 32 V3 (50.2 x 25.5 mm PCB, 0.96" OLED, USB-C, IPEX 1.0)
 *   - Integrated +23mm internal coax bay + solid SMA female bulkhead mount (6.6mm) on the +X wall
 *     so your ANT0004 U.FL-to-SMA pigtail curls stress-free inside (zero strain on the tiny IPEX jack,
 *     and you can pop the lid off anytime without disconnecting the antenna!)
 *   - Generous open-top USB-C port relief slot (14.5 x 8.0mm) for thick 1m USB-C to USB-A cables
 *   - Crisp 45-deg beveled OLED window + status LED pinhole + PRG/RST paperclip access holes
 *   - Dust-resistant side ventilation louvers (solid unbroken roof above PCB except OLED window)
 *   - Zero screws: 4 internal snap-fit detents + fingernail pry-notch + screwless internal PCB cradle
 */

/* [Render Selection] */
part_to_render = "both"; // [both:Base + Lid (Print Plate), base:Base Only, lid:Snap-On Lid Only]

/* [Heltec WiFi LoRa 32 V3 Board Calibration] */
pcb_l = 50.2;
pcb_w = 25.5;
pcb_t = 1.6;
// Distance from USB-C edge of PCB to center of 0.96" OLED active display (adjustable +-2mm for clone batches)
oled_center_from_usb = 25.5; // [22.0:0.5:29.0]
oled_win_l = 24.5;           // Active screen is ~21.7mm -> generous margin prevents cropping
oled_win_w = 13.5;           // Active screen is ~10.9mm
// Clearance below PCB (6.0mm clears ESP32-S3/SX1262 shield & SH1.25 jack; increase to 9.5mm if male headers soldered)
pcb_under_clearance = 6.0;   // [5.0:0.5:11.0]
// Clearance above PCB top surface (6.6mm clears the ~5.8mm-tall OLED glass & 3.2mm USB-C port)
pcb_above_clearance = 6.6;   // [6.0:0.2:8.5]

/* [External Antenna & USB-C Options] */
// Dedicated internal coax loop bay length past the antenna end of the Heltec V3 PCB
coax_bay_l = 23.0;           // [16.0:1.0:35.0]
// SMA bulkhead mount hole on +X end wall (6.6mm fits standard ANT0004 SMA female bulkhead thread + nut)
sma_hole_d = 6.6;            // [4.5:0.1:8.0]
// Set true to add a flat anti-rotation key to the SMA hole (5.9mm flat); false for round 6.6mm hole (easiest fit)
sma_d_flat = false;
// USB-C cable plug hood relief cutout width on -X wall
usbc_slot_w = 14.5;

/* [Enclosure Shell & Snap-Fit Tolerances] */
wall = 2.4;                  // 2.4mm ideal for ANT0004 SMA bulkhead threads & rigid walls
floor_t = 2.2;
lid_t = 2.2;
pcb_fit_clear = 0.6;         // Total XY wiggle room around PCB
lid_lip_clear = 0.25;        // Per-side print clearance for smooth snap-fit lid
outer_r = 3.5;

/* [Hidden] */
$fn = 64;
inner_l = pcb_l + pcb_fit_clear + coax_bay_l; // 73.8mm (X ∈ [-36.9, +36.9])
inner_w = pcb_w + 2.5;                        // 28.0mm (Y ∈ [-14.0, +14.0], holds 25.5mm PCB on 1.25mm rails)
inner_h = pcb_under_clearance + pcb_t + pcb_above_clearance; // 14.2mm
outer_l = inner_l + 2 * wall;                 // 78.6mm
outer_w = inner_w + 2 * wall;                 // 32.8mm
base_h  = floor_t + inner_h;                  // 16.4mm (total assembled height with lid = 18.6mm)

// Coordinate reference (X = -inner_l/2 is inner USB-C wall; X = +inner_l/2 is inner SMA wall)
pcb_x0 = -inner_l / 2 + 0.3;                  // USB-C edge of PCB (-36.6mm)
pcb_x1 = pcb_x0 + pcb_l;                      // Antenna edge of PCB (+13.6mm)
pcb_z_bot = floor_t + pcb_under_clearance;    // Bottom of PCB (8.2mm)
pcb_z_top = pcb_z_bot + pcb_t;                // Top of PCB (9.8mm)
oled_cx = pcb_x0 + oled_center_from_usb;      // OLED center X (-11.1mm)

module rbox(l, w, h, r) {
    safe_r = max(0.4, min(r, min(l, w) / 2 - 0.1));
    hull() {
        for (x = [-l/2 + safe_r, l/2 - safe_r])
            for (y = [-w/2 + safe_r, w/2 - safe_r])
                translate([x, y, 0])
                    cylinder(r = safe_r, h = h);
    }
}

module rbox_chamfer_bottom(l, w, h, r, ch) {
    safe_r = max(0.8, min(r, min(l, w) / 2 - 0.1));
    safe_ch = min(ch, safe_r - 0.3);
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
// 1. GATEWAY BASE (Holds Heltec V3 + Internal Coax Bay + +X SMA Bulkhead + -X USB-C)
// =============================================================================
module gateway_base() {
    rail_w = (inner_w - (pcb_w + pcb_fit_clear)) / 2; // ~0.95mm side centering cheek
    ledge_w = 2.4;                                    // Support shelf reaching ~1.4mm under PCB outer edges

    difference() {
        union() {
            // 1. Main chamfered desktop base shell
            difference() {
                rbox_chamfer_bottom(outer_l, outer_w, base_h, outer_r, 1.0);
                translate([0, 0, floor_t])
                    rbox(inner_l, inner_w, inner_h + 1.0, max(1.0, outer_r - wall));
            }

            // 2. Screwless Heltec V3 PCB Cradle Rails (along +-Y inner walls in the PCB zone X ∈ [pcb_x0, pcb_x1])
            //    Leaves entire center open underneath for ESP32-S3, SX1262, CP2102 & SH1.25 battery socket!
            for (sy = [-1, 1]) {
                // Lower support shelf up to pcb_z_bot (Z = floor_t .. 8.2mm) with 45-deg bottom fillet
                translate([(pcb_x0 + pcb_x1)/2, sy * (inner_w/2 - ledge_w/2 + 0.1), floor_t + pcb_under_clearance/2])
                    cube([pcb_l - 2.0, ledge_w + 0.2, pcb_under_clearance], center = true);

                // Side PCB centering cheeks (Z = pcb_z_bot .. pcb_z_top + 1.4mm) keeping 25.5mm PCB centered in Y
                translate([(pcb_x0 + pcb_x1)/2, sy * (inner_w/2 - rail_w/2 + 0.05), pcb_z_bot + (pcb_t + 1.4)/2])
                    cube([pcb_l - 2.0, rail_w + 0.1, pcb_t + 1.4], center = true);
            }

            // 3. Two rear PCB end-stops at X = pcb_x1 (+13.6mm, +-Y corners only -> center stays 100% open for coax pigtail!)
            for (sy = [-1, 1])
                translate([pcb_x1 + 1.2, sy * (inner_w/2 - 3.0), floor_t + (pcb_under_clearance + pcb_t + 1.4)/2])
                    cube([2.0, 6.0, pcb_under_clearance + pcb_t + 1.4], center = true);

            // 4. Internal coax guide post inside +X bay (gently keeps the U.FL pigtail loop away from the OLED & snap lip)
            translate([pcb_x1 + coax_bay_l/2, 0, floor_t])
                cylinder(d = 4.5, h = 4.0);
        }

        // A. Open-Top USB-C Cable Cutout on -X Wall (0 supports! Drops board straight in, fits thick 1m USB-C hoods!)
        //    Bottom sits at Z = pcb_z_bot - 1.0 = 7.2mm (2.6mm below USB-C port center at Z = 11.4mm)
        hull() {
            for (dy = [-(usbc_slot_w/2 - 2.5), (usbc_slot_w/2 - 2.5)]) {
                translate([-outer_l/2, dy, pcb_z_bot + 1.5])
                    rotate([0, 90, 0])
                        cylinder(d = 5.0, h = wall * 3.0, center = true);
                translate([-outer_l/2, dy, base_h + 2.0])
                    rotate([0, 90, 0])
                        cylinder(d = 5.0, h = wall * 3.0, center = true);
            }
        }

        // B. Solid SMA Female Bulkhead Hole on +X Wall (centered at Y = 0, Z = 10.0mm -> clears floor, lid & nut!)
        translate([outer_l/2, 0, 10.0])
            rotate([0, 90, 0])
                difference() {
                    cylinder(d = sma_hole_d, h = wall * 3.0, center = true);
                    if (sma_d_flat) {
                        translate([sma_hole_d/2 - 0.35, 0, 0])
                            cube([1.0, sma_hole_d + 2.0, wall * 4.0], center = true);
                    }
                }

        // C. Four Internal Snap-Fit Detent Recesses on +-Y Walls (match lid's 4 snap beads at Z_base = 14.3mm; 45-deg roofs!)
        for (x_det = [-22.0, 16.0])
            for (sy = [-1, 1])
                hull() {
                    translate([x_det, sy * (inner_w/2 - 0.1), base_h - 3.0])
                        cube([9.0, 0.2, 0.2], center = true);
                    translate([x_det, sy * (inner_w/2 + 0.65), base_h - 2.1])
                        cube([9.0, 0.2, 0.9], center = true);
                    translate([x_det, sy * (inner_w/2 - 0.1), base_h - 1.1])
                        cube([9.0, 0.2, 0.2], center = true);
                }

        // D. Narrow Dust-Resistant Side Cooling Slots (1.6mm wide, low on +-Y walls — blocks falling dust, vents ESP32-S3 heat!)
        for (x_vent = [-24.0, -16.0, -8.0, 0.0, 8.0])
            translate([x_vent, 0, floor_t + 3.2])
                rotate([90, 0, 0])
                    hull() {
                        translate([0, -1.0, 0]) cylinder(d = 1.6, h = outer_w + 4.0, center = true);
                        translate([0,  1.0, 0]) cylinder(d = 1.6, h = outer_w + 4.0, center = true);
                    }

        // E. Subtle Fingernail Pry-Notch at top rim of +X wall (above SMA hole) for 1-second tool-less lid opening
        translate([outer_l/2, 0, base_h])
            cube([2.4, 10.0, 2.2], center = true);
    }
}

// =============================================================================
// 2. SNAP-ON LID (Prints upside-down at Z=0; flip 180 deg around X to snap onto base!)
//    Because flipping around X preserves X exactly, -X = USB-C end and +X = SMA end.
// =============================================================================
module gateway_lid() {
    lip_l = inner_l - 2 * lid_lip_clear; // 73.3mm
    lip_w = inner_w - 2 * lid_lip_clear; // 27.5mm
    lip_h = 3.4;                         // Drops 3.4mm inside base (Z_lid = 2.2..5.6mm)
    lip_t = 1.5;                         // Compliant wall thickness for crisp snap-fit flex

    difference() {
        union() {
            // 1. Sleek chamfered roof plate (prints flat face-down at Z = 0..lid_t)
            rbox_chamfer_bottom(outer_l, outer_w, lid_t, outer_r, 0.8);

            // 2. Inner alignment & snap-fit perimeter lip (stopped 2.8mm short of +X SMA wall to give SMA hex nut wide wrench room!)
            translate([-1.4, 0, lid_t - 0.01])
                difference() {
                    rbox(lip_l - 2.8, lip_w, lip_h + 0.01, max(0.8, outer_r - wall - lid_lip_clear));
                    translate([0, 0, -0.5])
                        rbox(lip_l - 2.8 - 2 * lip_t, lip_w - 2 * lip_t, lip_h + 1.5, max(0.4, outer_r - wall - lid_lip_clear - lip_t));
                }

            // 3. Four Compliant Snap-Fit Beads on +-Y Lip Sides (engage base wall detents at Z_lid = lid_t + 2.1mm = 4.3mm!)
            for (x_det = [-22.0, 16.0])
                for (sy = [-1, 1])
                    hull() {
                        translate([x_det, sy * (lip_w/2 - 0.1), lid_t + 1.3])
                            cube([8.0, 0.2, 0.2], center = true);
                        translate([x_det, sy * (lip_w/2 + 0.55), lid_t + 2.1])
                            cube([8.0, 0.2, 0.7], center = true);
                        translate([x_det, sy * (lip_w/2 - 0.1), lid_t + 2.9])
                            cube([8.0, 0.2, 0.2], center = true);
                    }

            // 4. Two Gentle PCB Hold-Down Posts (land 0.2mm above the antenna-end corners of the Heltec V3 PCB -> zero rattle!)
            //    Lid inner ceiling sits at Z_base = 16.4mm; PCB top is at 9.8mm -> gap = 6.6mm -> post length = 6.3mm!
            for (sy = [-1, 1])
                translate([pcb_x1 - 2.5, sy * (pcb_w/2 - 1.5), lid_t - 0.01])
                    cylinder(d = 3.2, h = pcb_above_clearance - 0.3);

            // 5. USB-C Top Cap Tongue (sits flush inside -X wall X ∈ [-39.3,-36.9], capping top 1.4mm of open-top USB-C slot!)
            translate([-(inner_l/2 + wall/2), 0, lid_t + 0.7 - 0.01])
                cube([wall - 0.3, usbc_slot_w - 0.6, 1.4], center = true);
        }

        // A. Crisp 45-Deg Beveled 0.96" OLED Viewing Window (centered at oled_cx = -11.1mm, Y = 0)
        //    Through-cutout 24.5 x 13.5mm; outer face chamfers out to 27.5 x 16.5mm at Z = 0 for wide viewing angle!
        translate([oled_cx, 0, -0.5])
            rbox(oled_win_l, oled_win_w, lid_t + 2.0, 1.0);
        hull() {
            translate([oled_cx, 0, -0.1])
                rbox(oled_win_l + 2.8, oled_win_w + 2.8, 0.2, 1.5);
            translate([oled_cx, 0, 1.4])
                rbox(oled_win_l, oled_win_w, 0.2, 1.0);
        }

        // B. Status LED Viewing Pinhole (lets you see white packet-RX blink near USB-C end!)
        translate([pcb_x0 + 9.0, 0, -0.5])
            cylinder(d = 2.6, h = lid_t + 2.0);

        // C. Paperclip Reset / Boot (RST & PRG) Access Pinholes (near USB-C corners, X = pcb_x0 + 5.5mm, Y = +-7.5mm)
        for (sy = [-1, 1])
            translate([pcb_x0 + 5.5, sy * 7.5, -0.5])
                cylinder(d = 2.6, h = lid_t + 2.0);

        // D. Clearance relief in -X inner lip so USB-C cable hood never touches the lid's inner alignment lip!
        translate([-inner_l/2 + 2.0, 0, lid_t + 1.2 + lip_h/2])
            cube([6.0, usbc_slot_w + 1.0, lip_h + 2.0], center = true);
    }
}

// =============================================================================
// PRINT PLATE LAYOUT (Fits in 80 x 78 mm — 100% support-free!)
// =============================================================================
if (part_to_render == "base") {
    gateway_base();
} else if (part_to_render == "lid") {
    gateway_lid();
} else {
    translate([0, -24.0, 0]) gateway_base();
    translate([0,  24.0, 0]) gateway_lid();
}
