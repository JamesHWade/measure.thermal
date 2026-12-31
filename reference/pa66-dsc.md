# Measured DSC curves of polyamide 66

Two text files hold a heating and a cooling segment of the same
polyamide 66 sample, measured on a NETZSCH DSC 204 F1 Phoenix at 10
K/min under nitrogen. `pa66-heating.txt` is the second heating.
`pa66-cooling.txt` is the cooling segment before it.

## Format

Each file starts with the header of the instrument export, followed by
the temperature in degrees Celsius, the time in minutes and the heat
flow in mW/mg. Columns are separated by semicolons, and numbers use a
decimal comma. An exothermic event points down (`#EXO:-1`). The sample
mass was 11.982 mg, and the heat flow is already divided by it.

The cooling file lists temperature rising, so its time runs backward.

## Source

Krause, B. (2025), Zenodo,
[doi:10.5281/zenodo.15845146](https://doi.org/10.5281/zenodo.15845146) ,
licensed under [CC BY
4.0](https://creativecommons.org/licenses/by/4.0/). The data were used
in Krause, B., Kroschwald, L., and Pötschke, P. (2019), *Polymers*, 11,
122, [doi:10.3390/polym11010122](https://doi.org/10.3390/polym11010122)
.

The files were changed for this package. Rows outside 150 to 290 degrees
Celsius, the sensitivity column and the operator line were removed, the
text was converted to UTF-8, and the column names were corrected.

## Examples

``` r
path <- system.file("extdata", "pa66-heating.txt", package = "measure.thermal")
readLines(path, n = 28, encoding = "UTF-8")
#>  [1] "#FILE:PA66_rein.ngb-sd7"              
#>  [2] "#FORMAT:NETZSCH5"                     
#>  [3] "#IDENTITY:PA66_rein"                  
#>  [4] "#DECIMAL:COMMA"                       
#>  [5] "#SEPARATOR:SEMICOLON"                 
#>  [6] "#MTYPE:DSC"                           
#>  [7] "#INSTRUMENT:NETZSCH DSC 204F1 Phoenix"
#>  [8] "#PROJECT:Masterarbeit"                
#>  [9] "#DATE/TIME:08.04.2013 15:53:02"       
#> [10] "#CORR. FILE:"                         
#> [11] "#LABORATORY:T06"                      
#> [12] "#REMARK:"                             
#> [13] "#SAMPLE:PA66_rein"                    
#> [14] "#SAMPLE MASS /mg:11,982"              
#> [15] "#MATERIAL:"                           
#> [16] "#REFERENCE:-----"                     
#> [17] "#REFERENCE MASS /mg:0"                
#> [18] "#TYPE OF CRUCIBLE:Pan Al, pierced lid"
#> [19] "#SAMPLE CRUCIBLE MASS /mg:0"          
#> [20] "#REFERENCE CRUCIBLE MASS /mg:0"       
#> [21] "#CORR. CODE:A00"                      
#> [22] "#EXO:-1"                              
#> [23] "#RANGE:0/10.0(K/min)/290"             
#> [24] "#SEGMENT:S7/7"                        
#> [25] ""                                     
#> [26] "##Temp./°C;Time/min;DSC/(mW/mg)"      
#> [27] "150,00736;80,02333;0,45293"           
#> [28] "150,02403;80,02500;0,45295"           
```
