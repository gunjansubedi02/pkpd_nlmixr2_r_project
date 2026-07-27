# Setting up R and running the nlmixr2 script

This guide assumes zero prior R experience. Follow it in order.

## 1. Install R

Download and install R itself first (this is the language/engine):

- Windows/Mac: https://cran.r-project.org/ -> pick your OS -> download the installer -> run it like any other program
- Linux: `sudo apt install r-base` (Ubuntu/Debian) or your distro's equivalent

You will not interact with plain R directly much. It runs underneath RStudio.

## 2. Install RStudio

RStudio is the application you will actually use day to day. It is to R what a code editor is to Python — it is not required technically, but almost everyone uses it.

- Download the free "RStudio Desktop" version: https://posit.co/download/rstudio-desktop/
- Install it after R is installed

Open RStudio. You will see four panels: a script editor (top left), a console (bottom left, where code actually runs), an environment/history panel (top right), and a files/plots/packages panel (bottom right).

## 3. The absolute minimum R you need to know

- Assignment uses `<-` instead of `=`. Example: `x <- 5`
- Run a line of code with your cursor on it by pressing Ctrl+Enter (Windows/Linux) or Cmd+Enter (Mac)
- Install a package once with `install.packages("packagename")`
- Load an installed package at the start of a script with `library(packagename)`
- `#` starts a comment, same as Python

That is genuinely enough to get through the script below.

## 4. Set up the project folder

Create a folder anywhere on your computer, for example `pkpd_r_project`, with this structure:

```
pkpd_r_project/
  nlmixr2_pk_model.R
  data/
    simulated_pk_data.csv
    individual_parameter_estimates.csv
  figures/
```

Put the provided `nlmixr2_pk_model.R` file directly in that top folder, and the two CSV files inside `data/`. The `figures` folder can start empty; the script will save plots into it.

In RStudio: File -> Open Project -> New Project -> Existing Directory -> select this folder. This makes sure R looks for files in the right place (the script uses relative paths like `data/simulated_pk_data.csv`, so the project folder has to be your "working directory").

## 5. Install the required packages

In the RStudio console (bottom left panel), run these one at a time and wait for each to finish before running the next:

```r
install.packages("dplyr")
install.packages("nlmixr2")
install.packages("vpc")
install.packages("ggplot2")
```

`nlmixr2` is a large package with several dependencies and can take several minutes to install the first time. This is normal.

## 6. Run the script

Open `nlmixr2_pk_model.R` in RStudio. You can run it in two ways:

- Line by line: click into the script, put your cursor on the first line, press Ctrl+Enter repeatedly to step through it and watch what each section does
- All at once: click the "Source" button at the top of the script editor

The model fitting step (section 3, `nlmixr2(...)`) is the slow part — it may take one to several minutes and will print numbered iterations to the console as it works. That output is normal and worth watching; each iteration shows the optimizer converging.

## 7. What to expect as output

- `data/nlmixr2_population_estimates.csv` — the population parameter estimates
- `data/nlmixr2_individual_etas.csv` — individual random effect estimates
- `figures/nlmixr2_gof_panel.png` — goodness-of-fit diagnostic plots
- `figures/nlmixr2_vpc.png` — visual predictive check
- A printed comparison in the console between the nlmixr2 (FOCEI) clearance estimate and the Python Standard Two-Stage clearance estimate — these should be reasonably close, which is a useful sanity check that both approaches are recovering the same underlying model correctly

## 8. If something errors

Two common issues:

- A package fails to install because of a missing system dependency. The error message in RStudio will usually name the missing library. On Mac this is often solved by installing Xcode command line tools (`xcode-select --install` in Terminal); on Linux it is usually a matter of `sudo apt install` for whatever is named.
- `nlmixr2` specifically sometimes needs a working C++ compiler toolchain (it compiles the model into fast code before fitting). On Windows this means installing "Rtools" first, from https://cran.r-project.org/bin/windows/Rtools/, matching the Rtools version to your R version.

If you hit an error, copy the exact message and bring it back here — I can walk through it with you.

## 9. Comparing to the Python notebook

Once you have both results, the interesting comparison is:

- Population CL, V, ka: FOCEI (nlmixr2) vs Standard Two-Stage (Python) — should be close since both are fit to the same simulated data
- Standard errors: only FOCEI gives you these properly; Standard Two-Stage does not produce valid parameter uncertainty
- Shrinkage: nlmixr2 reports eta shrinkage per parameter, which tells you how much individual estimates were pulled toward the population mean due to sparse data — this diagnostic has no equivalent in the Python notebook

Mentioning this comparison explicitly in your portfolio write-up is a good way to show you understand not just how to run each tool, but why the estimation methods differ.
