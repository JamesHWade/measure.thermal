# measure.thermal

measure.thermal extends [measure](https://github.com/JamesHWade/measure)
to thermal analysis. It is new, and so far it only registers itself with
measure. No analysis functions have been added yet.

The first workflow measures one melting event in a differential scanning
calorimetry (DSC) heating segment: the peak temperature and the enthalpy
per gram ([measure
\#341](https://github.com/JamesHWade/measure/issues/341)).

measure already reads delimited instrument exports and stores the
curves.

## Installation

``` r

# install.packages("pak")
pak::pak("JamesHWade/measure.thermal")
```
