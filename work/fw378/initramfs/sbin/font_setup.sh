#!/bin/sh
#
# See main() function's comments for description of script.

readonly CACHE_DIR=/data/chrome/fontconfig
readonly CACHE_FILE_PATTERN="*-*.cache-[0-9]*"
readonly PREBUILT_DIR=/etc/fonts

#######################################
# Logs an info message to stdout.
# Globals:
#   None
# Arguments:
#   Info message.
# Returns:
#   None
#######################################
log_info() {
  echo -e "font_setup.sh INFO: ${1}"
}

#######################################
# Logs an error message to stderr.
# Globals:
#   None
# Arguments:
#   Error message.
# Returns:
#   None
#######################################
log_error() {
  >&2 echo -e "font_setup.sh ERROR: ${1}"
}

#######################################
# Deploys prebuilt font cache file to proper directory for use by cast_shell.
# Globals:
#   CACHE_DIR
#   CACHE_FILE_PATTERN
#   CACHE_FILE_REGEX
#   PREBUILT_DIR
# Arguments:
#   None
# Returns:
#   None
#######################################
main() {
  # Create cache directory if it doesn't already exist.
  mkdir -p "${CACHE_DIR}"

  # Give cache directory proper permissions if cast_shell has to write to it.
  chown chrome:chrome "${CACHE_DIR}"
  chmod 700 "${CACHE_DIR}"

  # Get the prebuilt font cache file name in prebuilt directory. Check that
  # there is 1 font cache file in there.
  local prebuilt_cache_file
  prebuilt_cache_file="$(find ${PREBUILT_DIR} -type f -name \
    ${CACHE_FILE_PATTERN} -exec basename {} \;)"

  # This condition checks if there was a cache file found (prebuilt_cache_file
  # is not empty).
  if ! echo "${prebuilt_cache_file}" | grep "." > /dev/null; then
    log_error "No font cache file found in ${PREBUILT_DIR}"
    exit 1
  fi

  # This condition checks if there were multiple cache files found.
  if ! echo "${prebuilt_cache_file}" | wc -l | grep "^1$" > /dev/null; then
    log_error "Multiple font cache files found in ${PREBUILT_DIR}"
    exit 1
  fi

  local prebuilt_cache_path
  prebuilt_cache_path="${PREBUILT_DIR}/${prebuilt_cache_file}"
  local final_cache_path
  final_cache_path="${CACHE_DIR}/${prebuilt_cache_file}"

  if /bin/exists "${final_cache_path}"; then
    # Check if contents are the same before copying to prevent an expensive
    # write if it's not necessary.
    if ! cmp "${prebuilt_cache_path}" "${final_cache_path}" > /dev/null; then
      log_info "Cache file with different contents found. Deploying prebuilt."
      cp "${prebuilt_cache_path}" "${final_cache_path}"
    else
      log_info "Same prebuilt cache file already on device."
    fi
  else
    log_info "Cache file not found. Deploying prebuilt."
    cp "${prebuilt_cache_path}" "${final_cache_path}"
  fi

  # Give cache file proper permissions.
  chown chrome:chrome "${final_cache_path}"
  chmod 700 "${final_cache_path}"
}

main "$@"
