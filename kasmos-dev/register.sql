INSERT INTO images (
  cores, description, docker_registry, docker_token, docker_user, image_src,
  enabled, available, friendly_name, memory_bytes, name, x_res, y_res,
  run_config, volume_mappings, persistent_profile_path, restrict_to_network,
  restrict_network_names, allow_network_selection, restrict_to_server, exec_config,
  restrict_to_zone, categories, require_gpu, gpu_count, gpu_graphics_acceleration,
  gpu_video_encoding, hidden, image_type, cpu_allocation_method, uncompressed_size_bytes,
  launch_config, is_remote_app, session_banner_force_disabled, filter_policy_force_disabled,
  override_egress_gateways, enforce_workspace_persistence
)
SELECT
  8,
  'KasmOS desktop with Visual Studio Code, Grok Build, Claude Code, Claude Desktop, Go, Rust, Node.js, Docker, Cloudflare Zero Trust, and Prism Download Manager.',
  NULL,
  NULL,
  NULL,
  image_src,
  true,
  false,
  'KasmOS Dev',
  33517297664,
  'kasmos-dev:1.19.0',
  x_res,
  y_res,
  '{"privileged":true,"mounts":[{"Type":"bind","Source":"/mnt/HDD1/shared","Target":"/shared"}]}'::json,
  volume_mappings,
  '/profiles/kasmos-dev/{username}/',
  restrict_to_network,
  restrict_network_names,
  allow_network_selection,
  restrict_to_server,
  exec_config,
  restrict_to_zone,
  '["Desktop", "Development"]'::json,
  require_gpu,
  gpu_count,
  gpu_graphics_acceleration,
  gpu_video_encoding,
  false,
  image_type,
  cpu_allocation_method,
  14147380359,
  launch_config,
  is_remote_app,
  session_banner_force_disabled,
  filter_policy_force_disabled,
  override_egress_gateways,
  enforce_workspace_persistence
FROM images
WHERE name = 'kasmweb/kasmos-desktop:1.19.0-rolling-weekly'
  AND NOT EXISTS (
    SELECT 1 FROM images WHERE name = 'kasmos-dev:1.19.0'
  );

INSERT INTO group_images (group_id, image_id)
SELECT '68d557ac-4cac-42cc-a9f3-1c7c853de0f3', image_id
FROM images
WHERE name = 'kasmos-dev:1.19.0'
  AND NOT EXISTS (
    SELECT 1
    FROM group_images gi
    JOIN images i ON i.image_id = gi.image_id
    WHERE i.name = 'kasmos-dev:1.19.0'
      AND gi.group_id = '68d557ac-4cac-42cc-a9f3-1c7c853de0f3'
  );

SELECT friendly_name, name, enabled, available, persistent_profile_path
FROM images
ORDER BY friendly_name;
