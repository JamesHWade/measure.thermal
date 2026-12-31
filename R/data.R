#' Measured DSC curves of polyamide 66
#'
#' Two text files hold a heating and a cooling segment of the same polyamide 66
#' sample, measured on a NETZSCH DSC 204 F1 Phoenix at 10 K/min under nitrogen.
#' `pa66-heating.txt` is the second heating. `pa66-cooling.txt` is the cooling
#' segment before it.
#'
#' @section Format:
#' Each file starts with the header of the instrument export, followed by the
#' temperature in degrees Celsius, the time in minutes and the heat flow in mW/mg.
#' Columns are separated by semicolons, and numbers use a decimal comma. An
#' exothermic event points down (`#EXO:-1`). The sample mass was 11.982 mg, and the
#' heat flow is already divided by it.
#'
#' The cooling file lists temperature rising, so its time runs backward.
#'
#' @section Source:
#' Krause, B. (2025), Zenodo, \doi{10.5281/zenodo.15845146}, licensed under
#' [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The data were used in
#' Krause, B., Kroschwald, L., and Pötschke, P. (2019), *Polymers*, 11,
#' 122, \doi{10.3390/polym11010122}.
#'
#' The files were changed for this package. Rows outside 150 to 290 degrees
#' Celsius, the sensitivity column and the operator line were removed, the text
#' was converted to UTF-8, and the column names were corrected.
#'
#' @name pa66-dsc
#' @examples
#' path <- system.file("extdata", "pa66-heating.txt", package = "measure.thermal")
#' readLines(path, n = 28, encoding = "UTF-8")
NULL
