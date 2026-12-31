.onLoad <- function(libname, pkgname) {
  measure::register_measure_pack(
    pack_name = pkgname,
    technique = "Thermal analysis",
    description = "DSC heating segments and melting events"
  )
}
