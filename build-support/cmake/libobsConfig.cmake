# Headers come from the OBS sources, the import library is generated from the installed obs.dll.
if(NOT TARGET OBS::libobs)
  add_library(OBS::libobs UNKNOWN IMPORTED)
  set_target_properties(
    OBS::libobs
    PROPERTIES
      IMPORTED_CONFIGURATIONS Release
      IMPORTED_LOCATION_RELEASE "${OBS_IMPLIB_DIR}/obs.lib"
      INTERFACE_INCLUDE_DIRECTORIES "${DEPS_DIR}/obs-studio/libobs;${DEPS_DIR}/obs-deps/include;${CMAKE_CURRENT_LIST_DIR}/../include"
  )
endif()
set(libobs_FOUND TRUE)
