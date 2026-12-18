file(REMOVE_RECURSE
  "Omdrop/Desktop/Main.qml"
)

# Per-language clean rules from dependency scanning.
foreach(lang )
  include(CMakeFiles/omdrop-desktop_tooling.dir/cmake_clean_${lang}.cmake OPTIONAL)
endforeach()
