local M = {}

---Fetch workflow runs filtered by branch using gh CLI
---@param branch string Branch name to filter by
---@param callback fun(runs: table[]|nil, err: string|nil) Callback with runs or error
function M.fetch_runs_by_branch(branch, callback)
  local cmd = {
    'gh',
    'run',
    'list',
    '--branch',
    branch,
    '--json',
    'conclusion,createdAt,databaseId,displayTitle,headBranch,status,updatedAt',
  }

  vim.system(cmd, { text = true }, function(result)
    vim.schedule(function()
      if result.code ~= 0 then
        callback(nil, result.stderr)
        return
      end

      local ok, runs = pcall(vim.json.decode, result.stdout)
      if not ok then
        callback(nil, 'Failed to parse JSON response')
        return
      end

      callback(runs, nil)
    end)
  end)
end

---Fetch workflow runs using gh CLI
---@param workflow_file string Workflow file name (e.g., "ci.yml")
---@param callback fun(runs: table[]|nil, err: string|nil) Callback with runs or error
function M.fetch_runs(workflow_file, callback)
  local cmd = {
    'gh',
    'run',
    'list',
    '--workflow',
    workflow_file,
    '--json',
    'conclusion,createdAt,databaseId,displayTitle,headBranch,status,updatedAt',
  }

  vim.system(cmd, { text = true }, function(result)
    vim.schedule(function()
      if result.code ~= 0 then
        callback(nil, result.stderr)
        return
      end

      local ok, runs = pcall(vim.json.decode, result.stdout)
      if not ok then
        callback(nil, 'Failed to parse JSON response')
        return
      end

      callback(runs, nil)
    end)
  end)
end

---Fetch jobs and steps for a workflow run using gh CLI
---@param run_id number Workflow run ID (databaseId)
---@param callback fun(jobs: table|nil, err: string|nil) Callback with jobs object or error
function M.fetch_jobs(run_id, callback)
  local cmd = {
    'gh',
    'run',
    'view',
    tostring(run_id),
    '--json',
    'jobs',
  }

  vim.system(cmd, { text = true }, function(result)
    vim.schedule(function()
      if result.code ~= 0 then
        callback(nil, result.stderr)
        return
      end

      local ok, response = pcall(vim.json.decode, result.stdout)
      if not ok then
        callback(nil, 'Failed to parse JSON response')
        return
      end

      callback(response, nil)
    end)
  end)
end

---Fetch logs for a specific job using GitHub REST API
---Uses gh api with {owner}/{repo} placeholders (auto-resolved by gh cli)
---@param _ number Workflow run ID (unused, kept for API compatibility)
---@param job_id number Job ID (databaseId)
---@param callback fun(logs: string|nil, err: string|nil) Callback with logs text or error
function M.fetch_logs(_, job_id, callback)
  local api_path = string.format('repos/{owner}/{repo}/actions/jobs/%d/logs', job_id)
  local function finish(result)
    vim.schedule(function()
      if result.code ~= 0 then
        callback(nil, result.stderr)
        return
      end

      callback(result.stdout, nil)
    end)
  end

  vim.system({ 'gh', 'api', api_path, '--allow-escape-sequences' }, { text = true }, function(result)
    if result.code ~= 0 and (result.stderr or ''):find('unknown flag: --allow-escape-sequences', 1, true) then
      vim.system({ 'gh', 'api', api_path }, { text = true }, finish)
      return
    end

    finish(result)
  end)
end

---@class RerunOptions
---@field failed_only? boolean Whether to rerun only failed jobs (default: false)

---Rerun a workflow run using gh CLI
---@param run_id number Workflow run ID (databaseId)
---@param callback fun(err: string|nil) Callback with error or nil on success
---@param options? RerunOptions Rerun options
function M.rerun(run_id, callback, options)
  options = options or {}

  local cmd = {
    'gh',
    'run',
    'rerun',
    tostring(run_id),
  }

  if options.failed_only then
    table.insert(cmd, '--failed')
  end

  vim.system(cmd, { text = true }, function(result)
    vim.schedule(function()
      if result.code ~= 0 then
        callback(result.stderr)
        return
      end

      callback(nil)
    end)
  end)
end

---Cancel a running workflow run using gh CLI
---@param run_id number Workflow run ID (databaseId)
---@param callback fun(err: string|nil) Callback with error or nil on success
function M.cancel(run_id, callback)
  local cmd = {
    'gh',
    'run',
    'cancel',
    tostring(run_id),
  }

  vim.system(cmd, { text = true }, function(result)
    vim.schedule(function()
      if result.code ~= 0 then
        callback(result.stderr)
        return
      end

      callback(nil)
    end)
  end)
end

return M
