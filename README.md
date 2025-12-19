# Ada LP: Ada Linear Progamming

## Features

* Bindings to [glpk](https://www.gnu.org/software/glpk/)
  * Thin: auto-generated using gcc
  * Thick: artisanally hand-crafted Ada code
* All-Ada toy implementation (**planned**)
* Tests / Examples

## Dependencies

* Have I mentioned [glpk](https://www.gnu.org/software/glpk/)?

  You'll need to install it yourself.
* The [Functional](https://alire.ada.dev/crates/functional) crate

  (should auto-install)

## Installation
For now, 
1. Clone this repository.
1. If using alire, pin the folder in your project's alire.toml.
   
   If using something else (e.g., solely gpr) then modify your gpr file accordingly.
1. Ensure the following lines, or some superset thereof, are present in your gpr file:
   ```ada
   package Linker  is
      for Default_Switches("Ada") use ("-lglpk");
   end Linker;
   ```
   Otherwise, it won't build successfully.

## Usage

The thick binding is designed in such a way that
it is possible to specify constraints in as natural a method as possible.
The following is taken from a test program in the `tests` folder:
```ada
Program.Add_Constraint (X + Y + Z <= 100.0);
Program.Add_Constraint (10.0 * X + 4.0 * Y + 5.0 * Z <= 600.0);
Program.Add_Constraint (2.0 * X + 2.0 * Y + 6.0 * Z <= 300.0);
```
If you prefer more cumbersome methods of adding constraints,
that is also possible.

## Todo

Lots. Some of it is already specified above.

## Bugs

Probably.
