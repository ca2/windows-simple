# Windows Simple

Run the ca2 Simple Drawing sample in Visual Studio.

## Before you start

- Install Git for Windows with Git Bash.
- Install Visual Studio 2026 with **Desktop development with C++**, MSVC v145
  and a Windows SDK.
- Make sure Git can create symbolic links, for example with Windows Developer Mode.

## Clone and run

Open PowerShell in an empty folder and run these commands.

```powershell
git clone https://github.com/ca2/windows-simple
cd windows-simple
.\setup.cmd
```

When Visual Studio opens, press **F5**. You should see a gradient circle.
Select **box gradient** to draw a rounded rectangle.

Setup downloads the submodules at the versions recorded in Git. It uses
`tool/shell` to initialize the project and the ca2 build helper to download
the packages needed for **Debug x64**. The first build can take several minutes.

Setup installs missing [Windows tools](https://github.com/ca2/windows-tool)
in `%USERPROFILE%\code\operating_system\tool`. The build stores its SDK in
`..\operating_system\storage-windows` next to the checkout.

## Update

Save your work and close the solution before updating. Check for changes
with `git status --short --ignore-submodules=none`. Once your checkout is
clean, run `git pull --ff-only` and then `.\setup.cmd` again. This reuses
your installed Windows tools.

## Troubleshooting

- If F5 starts a different project, set **_app_simple_drawing** as the
  startup project and select **Debug** and **x64**.
- If the build fails, check `_project_root_instance/setup.log` for the first error.
- To build without opening Visual Studio, run `.\setup.cmd -NoOpen`.

## Try a change

In `source/app-simple/drawing/render_1through3.cpp`, find
`ppen->create_solid(4.0, argb(255, 50, 180, 255))`. Change `4.0` to `8.0`
and rebuild. In drawing mode 1 with **Simple** unchecked, the circle should
have a thicker outline.

The drawing code belongs to [app-simple](https://github.com/ca2/app-simple).
Run `git -C source/app-simple diff` to see your edit.
