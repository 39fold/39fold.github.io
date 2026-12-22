package main

import "core:fmt"
import "core:math"
import "core:strings"

// Selected points along the smoothed C-alpha trace of chain A, PDB 9QW9.
// Axial distance and radius in angstroms, then twist in degrees. Extend
// the first point to the seam and soften the twist for a legible silhouette.
@(rodata) VAULT_RIB := [?][3]f64{
    {0,179,2}, {66,185,.3}, {155,153,-.8}, {190,125,2.1},
    {208,102,19.7}, {275,90,75.3}, {322,60,102.4},
}

VAULT_COPIES :: 39
VAULT_YAW :: 0.45

// Follow one edge from the waist to the cap and the other in reverse.
// Joining curves at the midpoints keeps neighbouring ribbons flush.
vault_path :: proc(side, index: int) -> string {
    b := strings.builder_make()
    step := 2 * math.PI / VAULT_COPIES
    sign := f64(side)
    for edge in 0..<2 {
        points: [len(VAULT_RIB)][2]f64
        for k in 0..<len(points) {
            j := k if edge == 0 else len(points)-1-k
            axial, radius, twist := VAULT_RIB[j].x, VAULT_RIB[j].y, VAULT_RIB[j].z
            angle := .07 + (f64(index+edge)-.5)*step - sign*.42*twist*math.PI/180
            points[k] = {
                -sign*axial*math.cos(VAULT_YAW) + radius*math.cos(angle)*math.sin(VAULT_YAW),
                radius*math.sin(angle),
            }
        }
        strings.write_byte(&b, 'M' if edge == 0 else 'L')
        fmt.sbprintf(&b, "%.1f %.1f", points[0].x, points[0].y)
        for k in 1..<len(points)-1 {
            end := points[k+1]
            if k < len(points)-2 { end = (points[k]+end)*.5 }
            fmt.sbprintf(&b, "Q%.1f %.1f %.1f %.1f", points[k].x, points[k].y, end.x, end.y)
        }
    }
    strings.write_byte(&b, 'Z')
    return strings.to_string(b)
}

vault_svg :: proc() -> string {
    b := strings.builder_make()
    for side in ([2]int{-1,1}) {
        half := "left" if side==1 else "right"
        fmt.sbprintf(&b, `<g class="vault-%s">`+"\n", half)
        // Paint back to front. Reveal the left half around the rim,
        // starting with the highlighted protein nearest the viewer.
        for n in 0..<VAULT_COPIES {
            i := (VAULT_COPIES-n)/2
            if n%2 == 1 { i = -i }
            class := "vault-rib"
            if side==1 && i==0 { class = "vault-rib vault-key" }
            fmt.sbprintf(&b, `<path class="%s" d="%s"`, class, vault_path(side,i))
            if side==1 && i!=0 {
                delay := 760 + ((i+VAULT_COPIES)%VAULT_COPIES)*42
                fmt.sbprintf(&b, ` style="--wait:%dms"`, delay)
            }
            strings.write_string(&b, "/>\n")
        }
        if side == 1 {
            cap := VAULT_RIB[len(VAULT_RIB)-1]
            fmt.sbprintf(&b, `<ellipse cx="%.1f" rx="%.1f" ry="%.1f"/>`,
                -cap.x*math.cos(VAULT_YAW), cap.y*math.sin(VAULT_YAW), cap.y)
        } else {
            waist := VAULT_RIB[0].y
            fmt.sbprintf(&b, `<ellipse rx="%.1f" ry="%.1f" fill="url(#vault-interior)"/>`,
                waist*math.sin(VAULT_YAW), waist)
        }
        strings.write_string(&b, "</g>")
    }
    template := replace(#load("../../site/vault.html", string), "<!-- VAULT_STYLE -->", #load("../../site/vault.css", string))
    return replace(template, "<!-- RIBS -->", strings.to_string(b))
}
