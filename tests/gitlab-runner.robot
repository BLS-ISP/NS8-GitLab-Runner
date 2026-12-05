*** Settings ***
Library    SSHLibrary

*** Test Cases ***
Check if gitlab-runner is installed correctly
    ${output}  ${rc} =    Execute Command    add-module ${IMAGE_URL} 1
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    &{output} =    Evaluate    ${output}
    Set Suite Variable    ${module_id}    ${output.module_id}

Check if gitlab-runner can be configured
    ${tok1} =    Evaluate    "glrt-" + "TestSecret99"
    Set Suite Variable    ${tok1}
    ${payload} =    Evaluate    shlex.quote(json.dumps({"mode": "manual", "gitlab_url": "https://git.example.org", "runner_token": $tok1, "runner_description": "NS8 Scale Runner", "concurrent": 8, "check_interval": 5, "default_image": "docker.io/library/alpine:3.21", "pull_policy": "if-not-present", "expose_podman_socket": True, "privileged": False, "job_memory_limit": "2g", "job_cpu_limit": "2", "shm_size_mb": 512, "custom_runner_toml": "extra_hosts = [\"git.example.org:10.0.2.2\"]"}))    modules=json,shlex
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
    Should Be True    ${config.runner_token_set}
    Should Be True    ${config.configured}
    Should Contain    ${config.custom_runner_toml}    extra_hosts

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
    Should Contain    ${cfg_txt}    concurrent = 8
    Should Contain    ${cfg_txt}    memory = "2g"
    Should Contain    ${cfg_txt}    cpus = "2"
    Should Contain    ${cfg_txt}    /var/run/docker.sock:/var/run/docker.sock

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
    ${rc} =    Execute Command    api-cli run module/${module_id_2}/configure-module --data '{"mode": "manual", "gitlab_url": "https://git.example.org", "runner_token": "${tok2}", "concurrent": 4}'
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
