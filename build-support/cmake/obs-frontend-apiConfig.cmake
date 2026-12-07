if(NOT TARGET OBS::obs-frontend-api)
  add_library(OBS::obs-frontend-api UNKNOWN IMPORTED)
  set_target_properties(
    OBS::obs-frontend-api
    PROPERTIES
      IMPORTED_CONFIGURATIONS Release
      IMPORTED_LOCATION_RELEASE "${OBS_IMPLIB_DIR}/obs-frontend-api.lib"
      INTERFACE_INCLUDE_DIRECTORIES "${DEPS_DIR}/obs-studio/frontend/api"
  )
endif()
set(obs-frontend-api_FOUND TRUE)
