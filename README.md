# Green REFORM EU 3.0

GREU 3.0 is an extensible system of Dynamic General Equilibrium models implemented in Julia. The model system is built and maintained by [the Danish Research Institute for Economic Analysis and Modelling (DREAM)](https://dreamgruppen.dk/), welcomes contributions from the community and is free to use under an [MIT license](LICENSE).
The model system is designed to be used by policymakers and researchers to analyze the sustainability of policies, both fiscally and environmentally.

## Modularity
A key aim of the GREU project it is to maintain perfect modularity. In this section, we describe some of the principles and techniques used to maintain modularity. Many of the principles for modularity are inspired by software engineering best practices, which have been successfully applied in two large economic model project at the DREAM group, MAKRO and Green REFORM, but the techniques are further refined in this project.

Often, modularity comes with a real cost of increasing the level of abstraction in the system, e.g. by introducing intermediate variables that would always be eliminated in a typical academic paper. However, such intermediation between different components of the model system, can make the model easier to maintain and extend, as one can ideally work on changing one part of the system, without deeply understanding the rest of the model.

### Partial equilibrium
To do this, each module should aim to be solvable as a partial equilibrium model, taking endogenous variables from other modules as exogenous inputs. In the few cases where this is not possible, the module should at least be solvable together with the simplest possible version of another part of the model. For example, a labor market module may be dependent on a downward sloping demand curve for labor, but should be robust to how this curve is generated.

### Aggregate approximation
A useful technique for achieving modularity, is to start with simple aggregate relations, where a single variable sums up all the behavior of a more complicated micro-founded module.

For example, we may write an expression for the usercost of labor as

$$
p^L_t = w_t + LaborMarketFrictions_t
$$

where $w_t$ is the wage and $LaborMarketFrictions_t$ is initially exogenous and set to zero. We can then switch on a module for a complicated search and matching model of the labor market, and endogenize the $LaborMarketFrictions_t$ term.
As another example, it is also useful to write a single sector production function for aggregate output, e.g.

$$
GrossValueAdded_t = A_t K_t^{\alpha} L_t^{1-\alpha}
$$

despite having a large multi-industry model of production using nested CES trees. In this case, $K_t$ is a somewhat arbitrary aggregate of all capital stocks across industries, $L_t$ an aggregate of labor, and $A_t$ a residual term which captures productivity as well differences stemming from the "real" production function being neither Cobb-Douglas nor single sector.

This sort of aggregate approximation is surprisingly useful for analyzing the model in addition to enabling modularity. In a model with rich heterogeneity in production or households, there may be many shocks for which the heterogeneity is not important for the aggregate behavior. When effects of heterogeneity can be summarized in one or few variables, users can quickly see whether heterogeneity matters for a particular shock of interest, or when it can be safely ignored in terms of understanding the aggregate response.

### Prefer explicit variables over inserting expressions
In short model papers, we tend to insert derivatives used in optimizing behavior into the model equations, to see what the most compact form of a economic behavior relation looks like. In GREU, we prefer to use intermediate variables where meaningful rather than inserting expressions.
For example, we prefer to write a simple expression for the user cost of capital with adjustment costs as

$$
p^k_t = p^I_t - \beta (1-\delta) p^I_{t+1} + \frac{\partial AC_t}{\partial K_t} + \beta \frac{\partial AC_{t+1}}{\partial K_t}
$$

rather than inserting the derivatives into the equation.
In the code, we write the derivatives as explicit variables, e.g. *dKAdjCost2dK[k,i,t]* and *dKAdjCost2dKLag[k,i,t]* (see [variable naming conventions](#variable-names---in-code-and-in-documentation) in a section below).
This makes it much easier, both on paper and in the code, to change the functional form of the adjustment cost function, without having to meticulously track down all the places where the derivatives are used.

In terms of modularity, this allows us to keep the formulation of the function form of the adjustment cost function in a module, which can be easily switched with a different module. Of course, if we may want to make changes which cannot be captured in the existing framework, e.g. adding an additional time lead $\frac{\partial AC_{t+2}}{\partial K_t}$, in the example above. In this case, we modify the code in the module above, as necessary, while being mindful that the change is general enough to not be inconsistent with other modules.


### Core modules and dependencies
The core modules together form a very simple general equilibrium model of the economy.
These models are heavily interdependent, and should capture most of the interaction between different parts of the economy.

We use the term module for a set of variable definitions and equations and for its supporting code and documentation. This includes code that calibrates parameters and assigns data to variables. A cookbook for structuring a module is found in section [Module structure](#module-structure).

Peripheral modules can thus depend on the core modules always being included, and we should aim to keep interaction between modules contained in the core modules as far as possible. A set of peripheral modules may be heavily intertwined and depend on one another, but we should aim to only depend on the core modules as far as possible. For example, we should avoid using a specific tax policy variable from a peripheral tax module in a labor supply module. Instead, we could for example add a *marginal labor income tax rate* in a core module. This marginal tax rate can then be augmented in a tax module with complicated policies, and used to transfer the effects of the complicated tax rules to a labor market module, keeping the labor market module ignorant of the complexities of the tax rules.

As far as possible, the core modules are free from economic behavior in terms of decision making, and should be thought of as pure book-keeping models.
This has the added benefit, that the core modules can be used to verify internal consistency of a data set, catching mistakes in the data or the application of the data.

E.g. instead of starting with a model of CES demand for a number of consumption goods, we can write an equation which simply sets the demand for each good as a fixed budget share of aggregate consumption. This can be calibrated to any set of data, and we can check that budget shares sum to one etc. For the purpose of testing the data, the budget shares are calibrated, and otherwise thought of as exogenous. To add a CES demand system, we keep the budget share equations and simply endogenize the budget share variables in a new module.
As in previous example, such a simple model of budget shares is actually quite useful, for example allowing a user in a statistical agency to note that budget shares have changed more than is usual in preliminary data and raising a flag for further investigation.
A budget share model is also useful for shock analysis, where we can note that demand for a good has changed due to aggregate consumption changes or goods-specific effects that affect the budget share (or a combination).

### Fiscal sustainability modules

### Green transition modules

## Documentation
Each module should have corresponding documentation in the [Documentation subdirectory](Documentation).
To keep the documentation maintainable, documents need to be self-contained and avoid referring to specific implementation details of other modules, which might change over time.
For installation and instructions on running the model, see the [run guide](Documentation/Run_guide.md).

## Model source code
The source code defining all the model equations can be found in the [Model subdirectory](Model).
The Julia package entry point is [src/GREU.jl](src/GREU.jl). [Model.jl](Model/Model.jl) loads the model modules selected in [Settings.jl](Model/Settings.jl).
[RefreshData.jl](Model/RefreshData.jl) updates the data, [Calibrate.jl](Model/Calibrate.jl) runs the calibration and exports the baseline, and [Shock.jl](Model/Shock.jl) runs a shock against the calibrated baseline. [run.jl](Model/run.jl) shows a workflow that includes data preparation, calibration and reporting.

## Module structure
The entire code base can be thought of as a matrix structure, with phases as rows and modules as columns.
The phases are:
* Data reading
* Set and index definitions
* Variable definitions
* Data assignment and exogenous parameters
* Starting values (where needed)
* Equation definitions
* Calibration
* Tests

In each phase, each module does its own thing. E.g. in the variable definitions phase, each modules defines variables specific to that module. Variables used across modules should generally be defined in a *core module*.

A template for structuring a module is included in [ModuleTemplate.jl](Model/modules/ModuleTemplate.jl). To write a new module, start by copying the template and renaming the module. Add the module to the appropriate group in `Settings.jl` to control which modules are loaded and which are included in the model equations.

### Set definitions
Each module builds its sets and indices from its data and the sets defined in other modules. Define the indices before declaring the variables that use them. Logical conditions can be used to restrict variables to relevant combinations of indices.

### Variable definitions
In the Julia implementation, variables are defined using `@variables` from SquareModels. Variables may be indexed over different sets, with logical conditions controlling which combinations of index elements are defined.

Each module defines its own variables in the shared model and can assign tags to those variables. Tags allow variables to be grouped by their role in the model and can be combined without having to define a separate group for each combination of properties.

For example, a variable can be assigned the `ForecastConstant` tag if its exogenous value is to be held constant in the forecast. Other tags, defined in [Tags.jl](Model/Tags.jl), include `ForecastZero` and `DynamicCalibration`.

### Growth and inflation adjustment
Variables that need to be adjusted for growth or inflation are marked with the tags defined in [GrowthInflationAdjustment.jl](Model/GrowthInflationAdjustment.jl).

For example, *prices* are typically tagged `InflationAdjusted`, *quantities* are typically tagged `GrowthAdjusted`, and *values* can carry both tags to account for both growth and inflation. These tags follow the naming conventions described below. The function `adjust_growth_inflation!` converts assigned data to stationary model units before calibration.

### Equation definitions
Each module defines its own equations in a block using the `@block` macro from SquareModels. Each equation is paired with an endogenous variable and the indices over which the equation is defined.

For example, the following equation is adapted from the module template:

```julia
function define_equations()
  return @block model begin
    test_variable[t=t1:T], test_variable[t] == 1
  end
end
```

The endogenous variable does not necessarily appear in the equation itself. For example, an equilibrium condition can have a price as the endogenous variable, even though the equation equates supply and demand:

```julia
@block model begin
  p[t=t1:T], D[t] == S[t]
end
```

After defining equations in each module, the blocks are combined by `base_model(modules)` in `Model.jl`. The selected model modules determine which equation blocks are included in the complete model. This allows modules to be added or replaced while retaining the correspondence between equations and endogenous variables.

### Data and exogenous parameters
Each module reads the relevant data and defines an `assign_data!` function, which assigns the source values to the model's `ModelDictionary`. Data should be assigned as reported by the source rather than calculating calibrated parameters in advance. Missing data can be represented by `nothing`.

### Calibration
The function `define_calibration()` defines how a module is calibrated. Calibration starts from the module's equations and uses `@endo_exo_swap!` to make parameters endogenous and the corresponding observed data exogenous. Remaining endogenous variables with observed data can be swapped with their residuals.

The model is calibrated in two stages: static calibration followed by dynamic calibration. The static solution provides starting values for the dynamic solve. The calibrated baseline is saved in `Output/baseline.parquet`.

### Tests
Tests can be included in the modules, for example using `@test_constraint` in a block. The calibration script also checks residuals and runs a zero-shock test to verify that solving the calibrated model without changes reproduces the baseline.

### Julia and SquareModels
GREU 3.0 is written in [Julia](https://julialang.org/) using [SquareModels.jl](https://github.com/MartinBonde/SquareModels) and [JuMP](https://jump.dev/). SquareModels provides the tools for defining equation blocks, pairing equations with endogenous variables, assigning model data and solving the model.

The current solver configuration uses CONOPT4 through GAMS. An installation of [GAMS](https://www.gams.com/) and the appropriate solver license are therefore needed for the default configuration. The path to the local GAMS installation can be set in `Model/Settings.jl`. GAMS is used as a solver interface, not as the model implementation language.

### Julia packages
The packages needed to run GREU are specified in [Project.toml](Project.toml). The current project requires Julia 1.12 or a compatible later 1.x version.

To install the packages, open Julia in the repository root and run:

```julia
using Pkg
Pkg.activate(".")
Pkg.instantiate()
```

The project also depends on `DREAMMakieTheme`, which requires repository access to install in the current configuration. See the [run guide](Documentation/Run_guide.md) for further installation and solver configuration instructions.


## Variable names - in code and in documentation
For naming variables, we try to strike a balance between short-hand notation that makes dense equations easier to read, and longer names that are explicit and self-explanatory (as is usually good practice in code). Note that Greek letters written with Latin characters are neither short nor self-explanatory!

For short-hand notation, we defer to standard economic literature notation, e.g. Y is output, C is consumption, and so forth.
Variables which are naturally described as fractions are written using the numeral 2 as divider between the numerator and denominator, e.g. qX2qGDP = $X/GDP$.
In addition, to the roots of names, we use a system of prefixes and suffixes described in the subsections below.

Although Julia modules have their own namespaces, the model variables are declared in a shared model. Using longer, self-explanatory names helps avoid name collisions and improves the overall user experience.

### Prefix naming system:
- j - additive residual term
- f - factor, unspecified multiplicative parameter or variable.
- jf - multiplicative residual term (or equivalently, the combination of two prefixes, j and f = a residual added to a muliplicative factor)
- E - Expectations operator, rarely used, as leaded variables are used implicitly as model consistent expectations
- d - derivative, e.g. dY2dX = ∂Y/∂X
- s - structural version of variable
- m - marginal - used when marginal and average rates differ, e.g. mt = marginal tax rate. Usually it is better to use an explicit derivative.
- u - calibrated scale parameters (μ in documentation)
- t - tax rate
- r - unspecified rate or ratio
- e - exponent, typically an elasticity
- p - price, any variable adjusted by steady state rate of inflation (see [growth and inflation adjustment](#growth-and-inflation-adjustment))
- q - quantity, any variable adjusted by steady state rate of productivity growth
- v - value (= p*q), any variable adjusted by the product of steady state factors of inflation and productivity growth
- nv - present value (also adjusted by product of steady state factors of inflation and productivity growth)
- n - number of persons
- h - hours

### Suffixes and aggregation
To allow for varying levels of aggregation, depending on the number of modules included, we start with the shortest names for them most aggregate variables and add suffixes denoting dis-aggregate versions of the same variable. E.g. pC[t] is the price index of aggregate private consumption in year $t$. In the documentation, this appears as $p^C_{t}$ The price index of a specific type of consumption, $c$, is written as pC_c[c,t] in the source code. In the documentation, this appears as $p^C_{c,t}$, as we ommit the suffix. qC_c[c,t] is the equivalent real quantity of consumption in the source code. In the documentation we ommit the $q$ prefix and simply write $C_{c,t}$.

Multi-word identifiers are written in CamelCase.

## Data
The model data can be found in the [Data subdirectory](Data), organized by economic subject. [RefreshData.jl](Model/RefreshData.jl) contains the routines for updating data from Eurostat and preparing the data used in calibration. Some data also rely on other sources, such as the energy price data from Statistics Denmark.
