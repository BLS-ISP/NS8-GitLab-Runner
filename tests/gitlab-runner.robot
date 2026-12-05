*** Settings ***
Library    SSHLibrary

*** Test Cases ***
Check if gitlab-runner is installed correctly
    ${output}  ${rc} =    Execute Command    add-module ${IMAGE_URL} 1
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    &{output} =    Evaluate    ${output}
    Set Suite Variable    ${module_id}    ${output.module_id}

Check if manual mode normalizes URL and CLI snippet and starts service
    ${tok1} =    Evaluate    "glrt-" + "TestSecret99"
    Set Suite Variable    ${tok1}
    ${cli_snippet} =    Set Variable    gitlab-runner register --url https://git.example.org --token ${tok1}
    ${payload} =    Evaluate    shlex.quote(json.dumps({"mode": "manual", "gitlab_url": "git.example.org/admin/runners", "runner_token": $cli_snippet, "tls_skip_verify": True, "runner_description": "NS8 Scale Runner", "concurrent": 8, "check_interval": 5, "default_image": "docker.io/library/alpine:3.21", "pull_policy": "if-not-present", "expose_podman_socket": True, "privileged": False, "job_memory_limit": "2g", "job_cpu_limit": "2", "shm_size_mb": 512}))    modules=json,shlex
    ${rc} =    Execute Command    api-cli run module/${module_id}/configure-module --data ${payload}
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0

Check if gitlab-runner configuration is persisted and secrets are isolated
    ${output}  ${rc} =    Execute Command    api-cli run module/${module_id}/get-configuration
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    Should Not Contain    ${output}    ${tok1}
    &{config} =    Evaluate    json.loads($output)    modules=json
    Should Be Equal As Strings    ${config.mode}    manual
    Should Be Equal As Strings    ${config.gitlab_url}    https://git.example.org
    Should Be Equal As Strings    ${config.runner_description}    NS8 Scale Runner
    Should Be Equal As Integers    ${config.concurrent}    8
    Should Be Equal As Integers    ${config.shm_size_mb}    512
    Should Be True    ${config.expose_podman_socket}
    Should Be True    ${config.tls_skip_verify}
    Should Be True    ${config.runner_token_set}
    Should Be True    ${config.manual_token_set}
    Should Not Be True    ${config.cluster_token_set}
    Should Be True    ${config.configured}
    Should Be True    ${config.runner_active}

    # Re-save manual mode with empty runner_token to verify stored token is preserved
    ${re_payload} =    Evaluate    shlex.quote(json.dumps({"mode": "manual", "gitlab_url": "https://git.example.org", "runner_token": "", "concurrent": 6, "pull_policy": "always"}))    modules=json,shlex
    ${rc} =    Execute Command    api-cli run module/${module_id}/configure-module --data ${re_payload}
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0

    ${pw_mode}  ${rc} =    Execute Command    runagent -m ${module_id} stat -c %a passwords.env
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    Should Be Equal As Strings    ${pw_mode}    600

    ${env_txt}  ${rc} =    Execute Command    runagent -m ${module_id} cat environment
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    Should Not Contain    ${env_txt}    ${tok1}

    ${cfg_txt}  ${rc} =    Execute Command    runagent -m ${module_id} cat config.toml
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    Should Contain    ${cfg_txt}    concurrent = 6
    Should Contain    ${cfg_txt}    request_concurrency = 4
    Should Contain    ${cfg_txt}    memory = "2g"
    Should Contain    ${cfg_txt}    cpus = "2"
    Should Contain    ${cfg_txt}    /var/run/docker.sock:/var/run/docker.sock

Check if legacy registration token exchange works via GitLab API
    ${minted_tok} =    Evaluate    "glrtr-" + "MintedTok77"
    Set Suite Variable    ${minted_tok}
    ${mock_b64} =    Evaluate    base64.b64encode(chr(10).join(['import http.server,json', 'class H(http.server.BaseHTTPRequestHandler):', ' def do_POST(self):', chr(32)*2 + 'self.send_response(201);self.send_header("Content-Type","application/json");self.end_headers();self.wfile.write(json.dumps({"id":42,"token":"' + $minted_tok + '"}).encode())', ' def log_message(self,*a):pass', 'http.server.HTTPServer(("127.0.0.1",18089),H).handle_request()']).encode()).decode()    modules=base64
    Execute Command    echo ${mock_b64} | base64 -d > /tmp/mock_gl_reg.py
    Execute Command    nohup python3 /tmp/mock_gl_reg.py </dev/null >/dev/null 2>&1 &
    Sleep    1s
    ${leg_tok} =    Evaluate    "GR1348941" + "LegacyReg55"
    ${leg_payload} =    Evaluate    shlex.quote(json.dumps({"mode": "manual", "gitlab_url": "http://127.0.0.1:18089", "runner_token": $leg_tok, "runner_tags": "linux,podman", "run_untagged": True, "concurrent": 4, "pull_policy": "if-not-present"}))    modules=json,shlex
    ${rc} =    Execute Command    api-cli run module/${module_id}/configure-module --data ${leg_payload}
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0

    ${cfg_txt}  ${rc} =    Execute Command    runagent -m ${module_id} cat config.toml
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    Should Contain    ${cfg_txt}    ${minted_tok}
    Should Not Contain    ${cfg_txt}    ${leg_tok}
    Execute Command    rm -f /tmp/mock_gl_reg.py

Check cluster discovery, colocated loopback routing, and incompatible instance validation
    Execute Command    redis-cli hset cluster/module_node gitlab99 1
    Execute Command    redis-cli hset module/gitlab99/environment HOST git.example.org GITLAB_NGINX_PORT 20099 GITLAB_REGISTRY_HOST registry.example.org

    ${disc_out}  ${rc} =    Execute Command    api-cli run module/${module_id}/get-configuration
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    &{disc_cfg} =    Evaluate    json.loads($disc_out)    modules=json
    ${found_g99} =    Evaluate    any(i["value"] == "gitlab99" and i["compatible"] is False for i in $disc_cfg["gitlab_instances_list"])
    Should Be True    ${found_g99}

    # Attempt cluster mode against pre-1.2.1 gitlab99 -> should cleanly fail validation (rc != 0, validation error)
    ${bad_cluster} =    Evaluate    shlex.quote(json.dumps({"mode": "cluster", "gitlab_instance": "gitlab99"}))    modules=json,shlex
    ${rc} =    Execute Command    api-cli run module/${module_id}/configure-module --data ${bad_cluster}
    ...    return_rc=True  return_stdout=False
    Should Not Be Equal As Integers    ${rc}  0

    # Configure manual mode pointing to colocated git.example.org -> should auto-enable 10.0.2.2 loopback + extra_hosts
    ${coloc_payload} =    Evaluate    shlex.quote(json.dumps({"mode": "manual", "gitlab_url": "https://git.example.org", "runner_token": $tok1, "concurrent": 4, "pull_policy": "if-not-present"}))    modules=json,shlex
    ${rc} =    Execute Command    api-cli run module/${module_id}/configure-module --data ${coloc_payload}
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0

    ${cfg_loop}  ${rc} =    Execute Command    runagent -m ${module_id} cat config.toml
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    Should Contain    ${cfg_loop}    http://10.0.2.2:20099
    Should Contain    ${cfg_loop}    clone_url = "http://10.0.2.2:20099"
    Should Contain    ${cfg_loop}    slirp4netns:allow_host_loopback=true
    Should Contain    ${cfg_loop}    registry.example.org:10.0.2.2

    Execute Command    redis-cli hdel cluster/module_node gitlab99
    Execute Command    redis-cli del module/gitlab99/environment

Check if gitlab-runner services start and config.toml is valid
    ${rc} =    Execute Command    runagent -m ${module_id} systemctl --user is-active podman.socket gitlab-runner.service
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0

    ${list_out}  ${list_err}  ${rc} =    Execute Command    runagent -m ${module_id} podman exec gitlab-runner gitlab-runner list
    ...    return_rc=True  return_stderr=True
    Should Be Equal As Integers    ${rc}  0
    Should Contain    ${list_out}${list_err}    NS8 Scale Runner

Check if multiple gitlab-runner instances scale in parallel
    ${out2}  ${rc} =    Execute Command    add-module ${IMAGE_URL} 1
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    &{out2} =    Evaluate    ${out2}
    Set Suite Variable    ${module_id_2}    ${out2.module_id}

    ${tok2} =    Evaluate    "glrt-" + "SecondRun88"
    ${rc} =    Execute Command    api-cli run module/${module_id_2}/configure-module --data '{"mode": "manual", "gitlab_url": "https://git.example.org", "runner_token": "${tok2}", "concurrent": 4, "pull_policy": "if-not-present"}'
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0

    ${rc} =    Execute Command    runagent -m ${module_id_2} systemctl --user is-active podman.socket gitlab-runner.service
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0

    ${rc} =    Execute Command    remove-module --no-preserve ${module_id_2}
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0

Check if gitlab-runner is removed correctly
    ${rc} =    Execute Command    remove-module --no-preserve ${module_id}
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0
