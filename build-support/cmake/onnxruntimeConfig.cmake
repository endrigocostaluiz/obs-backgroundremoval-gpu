# The NuGet package ships no CMake config.
if(NOT TARGET onnxruntime::onnxruntime)
  add_library(onnxruntime::onnxruntime SHARED IMPORTED)
  set_target_properties(
    onnxruntime::onnxruntime
    PROPERTIES
      IMPORTED_CONFIGURATIONS Release
      IMPORTED_LOCATION_RELEASE "${DEPS_DIR}/ort/runtimes/win-x64/native/onnxruntime.dll"
      IMPORTED_IMPLIB_RELEASE "${DEPS_DIR}/ort/runtimes/win-x64/native/onnxruntime.lib"
      INTERFACE_INCLUDE_DIRECTORIES "${DEPS_DIR}/ort/build/native/include;${DEPS_DIR}/directml/include"
  )
endif()
set(onnxruntime_FOUND TRUE)
