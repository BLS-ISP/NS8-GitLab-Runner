<!--
  Copyright (C) 2026 Nethesis S.r.l.
  SPDX-License-Identifier: GPL-3.0-or-later
-->
<template>
  <cv-grid fullWidth>
    <cv-row>
      <cv-column class="page-title">
        <h2>{{ $t("settings.title") }}</h2>
      </cv-column>
    </cv-row>
    <cv-row v-if="error.getConfiguration">
      <cv-column>
        <NsInlineNotification
          kind="error"
          :title="$t('action.get-configuration')"
          :description="error.getConfiguration"
          :showCloseButton="false"
        />
      </cv-column>
    </cv-row>
    <cv-row>
      <cv-column>
        <NsInlineNotification
          kind="info"
          :title="$t('settings.isolation_banner_title')"
          :description="$t('settings.isolation_banner_description')"
          :showCloseButton="false"
        />
      </cv-column>
    </cv-row>
    <cv-row>
      <cv-column>
        <NsTile :light="true">
          <cv-form @submit.prevent="configureModule">
            <NsComboBox
              v-model.trim="mode"
              :autoFilter="false"
              :autoHighlight="true"
              :title="$t('settings.mode')"
              :label="$t('settings.choose_mode')"
              :options="modeOptions"
              :acceptUserInput="false"
              :showItemType="false"
              :invalid-message="error.mode"
              :disabled="loading.getConfiguration || loading.configureModule"
              ref="mode"
            />

            <template v-if="mode === 'cluster'">
              <NsInlineNotification
                v-if="!gitlab_instances_list.length"
                kind="warning"
                :title="$t('settings.no_cluster_gitlab_title')"
                :description="$t('settings.no_cluster_gitlab_description')"
                :showCloseButton="false"
              />
              <NsComboBox
                v-model.trim="gitlab_instance"
                :autoFilter="true"
                :autoHighlight="true"
                :title="$t('settings.gitlab_instance')"
                :label="$t('settings.choose_gitlab_instance')"
                :options="gitlab_instances_list"
                :clearFilterLabel="$t('settings.clear_selection')"
                :acceptUserInput="false"
                :showItemType="false"
                :invalid-message="error.gitlab_instance"
                :disabled="loading.getConfiguration || loading.configureModule"
                ref="gitlab_instance"
              />
              <NsTextInput
                :label="$t('settings.runner_tags')"
                v-model.trim="runner_tags"
                placeholder="linux,podman,high-cpu"
                :helper-text="$t('settings.runner_tags_helper')"
                :disabled="loading.getConfiguration || loading.configureModule"
                :invalid-message="error.runner_tags"
                ref="runner_tags"
              />
              <NsToggle
                :label="$t('settings.run_untagged')"
                value="run_untagged"
                :form-item="true"
                v-model="run_untagged"
                :disabled="loading.getConfiguration || loading.configureModule"
                ref="run_untagged"
              >
                <template slot="text-left">{{
                  $t("settings.disabled")
                }}</template>
                <template slot="text-right">{{
                  $t("settings.enabled")
                }}</template>
              </NsToggle>
              <NsToggle
                :label="$t('settings.protected_only')"
                value="protected_only"
                :form-item="true"
                v-model="protected_only"
                :disabled="loading.getConfiguration || loading.configureModule"
                ref="protected_only"
              >
                <template slot="text-left">{{
                  $t("settings.disabled")
                }}</template>
                <template slot="text-right">{{
                  $t("settings.enabled")
                }}</template>
              </NsToggle>
              <NsCheckbox
                v-if="configured && runner_token_set"
                :label="$t('settings.force_reregister')"
                v-model="force_reregister"
                :disabled="loading.getConfiguration || loading.configureModule"
                value="force_reregister"
              />
            </template>

            <template v-else>
              <NsTextInput
                :label="$t('settings.gitlab_url')"
                v-model.trim="gitlab_url"
                placeholder="https://git.example.org"
                :helper-text="$t('settings.gitlab_url_helper')"
                :disabled="loading.getConfiguration || loading.configureModule"
                :invalid-message="error.gitlab_url"
                ref="gitlab_url"
              />
              <NsTextInput
                :label="$t('settings.runner_token')"
                type="password"
                v-model.trim="runner_token"
                placeholder="glrt-..."
                :helper-text="
                  runner_token_set
                    ? $t('settings.runner_token_stored_helper')
                    : $t('settings.runner_token_helper')
                "
                :disabled="loading.getConfiguration || loading.configureModule"
                :invalid-message="error.runner_token"
                ref="runner_token"
              />
            </template>

            <NsTextInput
              :label="$t('settings.runner_description')"
              v-model.trim="runner_description"
              placeholder="NS8 Podman Runner"
              :helper-text="$t('settings.runner_description_helper')"
              :disabled="loading.getConfiguration || loading.configureModule"
              :invalid-message="error.runner_description"
              ref="runner_description"
            />
            <NsTextInput
              :label="$t('settings.concurrent')"
              type="number"
              v-model.trim="concurrent"
              placeholder="4"
              :helper-text="$t('settings.concurrent_helper')"
              :disabled="loading.getConfiguration || loading.configureModule"
              :invalid-message="error.concurrent"
              ref="concurrent"
            />
            <NsTextInput
              :label="$t('settings.check_interval')"
              type="number"
              v-model.trim="check_interval"
              placeholder="3"
              :helper-text="$t('settings.check_interval_helper')"
              :disabled="loading.getConfiguration || loading.configureModule"
              :invalid-message="error.check_interval"
              ref="check_interval"
            />
            <NsTextInput
              :label="$t('settings.default_image')"
              v-model.trim="default_image"
              placeholder="docker.io/library/alpine:latest"
              :helper-text="$t('settings.default_image_helper')"
              :disabled="loading.getConfiguration || loading.configureModule"
              :invalid-message="error.default_image"
              ref="default_image"
            />
            <NsComboBox
              v-model.trim="pull_policy"
              :autoFilter="false"
              :autoHighlight="true"
              :title="$t('settings.pull_policy')"
              :label="$t('settings.choose_pull_policy')"
              :options="pullPolicyOptions"
              :acceptUserInput="false"
              :showItemType="false"
              :invalid-message="error.pull_policy"
              :disabled="loading.getConfiguration || loading.configureModule"
              ref="pull_policy"
            />

            <cv-accordion class="mg-bottom-lg">
              <cv-accordion-item :open="limitsOpen">
                <template slot="title">{{
                  $t("settings.advanced_limits_section")
                }}</template>
                <template slot="content">
                  <NsTextInput
                    :label="$t('settings.job_cpu_limit')"
                    v-model.trim="job_cpu_limit"
                    placeholder="2"
                    :helper-text="$t('settings.job_cpu_limit_helper')"
                    :disabled="
                      loading.getConfiguration || loading.configureModule
                    "
                    :invalid-message="error.job_cpu_limit"
                    ref="job_cpu_limit"
                  />
                  <NsTextInput
                    :label="$t('settings.job_memory_limit')"
                    v-model.trim="job_memory_limit"
                    placeholder="2g"
                    :helper-text="$t('settings.job_memory_limit_helper')"
                    :disabled="
                      loading.getConfiguration || loading.configureModule
                    "
                    :invalid-message="error.job_memory_limit"
                    ref="job_memory_limit"
                  />
                  <NsTextInput
                    :label="$t('settings.shm_size_mb')"
                    type="number"
                    v-model.trim="shm_size_mb"
                    placeholder="256"
                    :helper-text="$t('settings.shm_size_mb_helper')"
                    :disabled="
                      loading.getConfiguration || loading.configureModule
                    "
                    :invalid-message="error.shm_size_mb"
                    ref="shm_size_mb"
                  />
                  <NsToggle
                    :label="$t('settings.expose_podman_socket')"
                    value="expose_podman_socket"
                    :form-item="true"
                    v-model="expose_podman_socket"
                    :disabled="
                      loading.getConfiguration || loading.configureModule
                    "
                    ref="expose_podman_socket"
                  >
                    <template slot="text-left">{{
                      $t("settings.disabled")
                    }}</template>
                    <template slot="text-right">{{
                      $t("settings.enabled")
                    }}</template>
                  </NsToggle>
                  <NsInlineNotification
                    v-if="expose_podman_socket"
                    kind="info"
                    :title="$t('settings.expose_podman_socket')"
                    :description="$t('settings.expose_podman_socket_notice')"
                    :showCloseButton="false"
                  />
                  <NsToggle
                    :label="$t('settings.privileged')"
                    value="privileged"
                    :form-item="true"
                    v-model="privileged"
                    :disabled="
                      loading.getConfiguration || loading.configureModule
                    "
                    ref="privileged"
                  >
                    <template slot="text-left">{{
                      $t("settings.disabled")
                    }}</template>
                    <template slot="text-right">{{
                      $t("settings.enabled")
                    }}</template>
                  </NsToggle>
                </template>
              </cv-accordion-item>

              <cv-accordion-item :open="customOpen">
                <template slot="title">{{
                  $t("settings.custom_section")
                }}</template>
                <template slot="content">
                  <div class="bx--form-item mg-bottom-md">
                    <cv-text-area
                      :label="$t('settings.custom_ca_cert')"
                      v-model.trim="custom_ca_cert"
                      placeholder="-----BEGIN CERTIFICATE-----"
                      :helper-text="
                        custom_ca_cert_set
                          ? $t('settings.custom_ca_cert_stored_helper')
                          : $t('settings.custom_ca_cert_helper')
                      "
                      :disabled="
                        loading.getConfiguration || loading.configureModule
                      "
                      :rows="5"
                      class="monospace-textarea"
                    />
                  </div>
                  <NsCheckbox
                    v-if="custom_ca_cert_set"
                    :label="$t('settings.clear_custom_ca_cert')"
                    v-model="clear_custom_ca_cert"
                    :disabled="
                      loading.getConfiguration || loading.configureModule
                    "
                    value="clear_custom_ca_cert"
                  />
                  <div class="bx--form-item mg-bottom-md">
                    <cv-text-area
                      :label="$t('settings.custom_runner_toml')"
                      v-model="custom_runner_toml"
                      placeholder='extra_hosts = ["git.internal:10.0.2.2"]'
                      :helper-text="$t('settings.custom_runner_toml_helper')"
                      :disabled="
                        loading.getConfiguration || loading.configureModule
                      "
                      :rows="6"
                      class="monospace-textarea"
                    />
                  </div>
                </template>
              </cv-accordion-item>
            </cv-accordion>

            <cv-row v-if="error.configureModule">
              <cv-column>
                <NsInlineNotification
                  kind="error"
                  :title="$t('action.configure-module')"
                  :description="error.configureModule"
                  :showCloseButton="false"
                />
              </cv-column>
            </cv-row>
            <NsButton
              kind="primary"
              :icon="Save20"
              :loading="loading.configureModule"
              :disabled="loading.getConfiguration || loading.configureModule"
              >{{ $t("settings.save") }}</NsButton
            >
          </cv-form>
        </NsTile>
      </cv-column>
    </cv-row>
  </cv-grid>
</template>

<script>
import to from "await-to-js";
import { mapState } from "vuex";
import {
  QueryParamService,
  UtilService,
  TaskService,
  IconService,
  PageTitleService,
} from "@nethserver/ns8-ui-lib";

export default {
  name: "Settings",
  mixins: [
    TaskService,
    IconService,
    UtilService,
    QueryParamService,
    PageTitleService,
  ],
  pageTitle() {
    return this.$t("settings.title") + " - " + this.appName;
  },
  data() {
    return {
      q: {
        page: "settings",
      },
      urlCheckInterval: null,
      mode: "cluster",
      gitlab_instance: "",
      gitlab_instances_list: [],
      gitlab_url: "",
      runner_token: "",
      runner_token_set: false,
      force_reregister: false,
      runner_description: "",
      runner_tags: "",
      run_untagged: true,
      protected_only: false,
      concurrent: "4",
      check_interval: "3",
      default_image: "docker.io/library/alpine:latest",
      pull_policy: "if-not-present",
      expose_podman_socket: false,
      privileged: false,
      job_memory_limit: "",
      job_cpu_limit: "",
      shm_size_mb: "256",
      custom_ca_cert: "",
      custom_ca_cert_set: false,
      clear_custom_ca_cert: false,
      custom_runner_toml: "",
      configured: false,
      limitsOpen: false,
      customOpen: false,
      loading: {
        getConfiguration: false,
        configureModule: false,
      },
      error: {
        getConfiguration: "",
        configureModule: "",
        mode: "",
        gitlab_instance: "",
        gitlab_url: "",
        runner_token: "",
        runner_description: "",
        runner_tags: "",
        concurrent: "",
        check_interval: "",
        default_image: "",
        pull_policy: "",
        job_memory_limit: "",
        job_cpu_limit: "",
        shm_size_mb: "",
      },
    };
  },
  computed: {
    ...mapState(["instanceName", "core", "appName"]),
    modeOptions() {
      return [
        {
          name: "cluster",
          label: this.$t("settings.mode_cluster"),
          value: "cluster",
        },
        {
          name: "manual",
          label: this.$t("settings.mode_manual"),
          value: "manual",
        },
      ];
    },
    pullPolicyOptions() {
      return [
        {
          name: "if-not-present",
          label: this.$t("settings.pull_policy_if_not_present"),
          value: "if-not-present",
        },
        {
          name: "always",
          label: this.$t("settings.pull_policy_always"),
          value: "always",
        },
        {
          name: "never",
          label: this.$t("settings.pull_policy_never"),
          value: "never",
        },
      ];
    },
  },
  beforeRouteEnter(to, from, next) {
    next((vm) => {
      vm.watchQueryData(vm);
      vm.urlCheckInterval = vm.initUrlBindingForApp(vm, vm.q.page);
    });
  },
  beforeRouteLeave(to, from, next) {
    clearInterval(this.urlCheckInterval);
    next();
  },
  created() {
    this.getConfiguration();
  },
  methods: {
    async getConfiguration() {
      this.loading.getConfiguration = true;
      this.error.getConfiguration = "";
      const taskAction = "get-configuration";
      const eventId = this.getUuid();

      this.core.$root.$once(
        `${taskAction}-aborted-${eventId}`,
        this.getConfigurationAborted
      );
      this.core.$root.$once(
        `${taskAction}-completed-${eventId}`,
        this.getConfigurationCompleted
      );

      const res = await to(
        this.createModuleTaskForApp(this.instanceName, {
          action: taskAction,
          extra: {
            title: this.$t("action." + taskAction),
            isNotificationHidden: true,
            eventId,
          },
        })
      );
      const err = res[0];

      if (err) {
        console.error(`error creating task ${taskAction}`, err);
        this.error.getConfiguration = this.getErrorMessage(err);
        this.loading.getConfiguration = false;
      }
    },
    getConfigurationAborted(taskResult, taskContext) {
      console.error(`${taskContext.action} aborted`, taskResult);
      this.error.getConfiguration = this.$t("error.generic_error");
      this.loading.getConfiguration = false;
    },
    getConfigurationCompleted(taskContext, taskResult) {
      this.loading.getConfiguration = false;
      const config = taskResult.output;

      this.gitlab_instances_list = Array.isArray(config.gitlab_instances_list)
        ? config.gitlab_instances_list
        : [];
      this.mode =
        config.mode ||
        (this.gitlab_instances_list.length ? "cluster" : "manual");
      this.gitlab_instance =
        config.gitlab_instance ||
        (this.gitlab_instances_list.length
          ? this.gitlab_instances_list[0].value
          : "");
      this.gitlab_url = config.gitlab_url || "";
      this.runner_token = "";
      this.runner_token_set = Boolean(config.runner_token_set);
      this.force_reregister = false;
      this.runner_description = config.runner_description || "";
      this.runner_tags = config.runner_tags || "";
      this.run_untagged =
        config.run_untagged !== undefined ? Boolean(config.run_untagged) : true;
      this.protected_only = Boolean(config.protected_only);
      this.concurrent = String(
        config.concurrent !== undefined ? config.concurrent : 4
      );
      this.check_interval = String(
        config.check_interval !== undefined ? config.check_interval : 3
      );
      this.default_image =
        config.default_image || "docker.io/library/alpine:latest";
      this.pull_policy = config.pull_policy || "if-not-present";
      this.expose_podman_socket = Boolean(config.expose_podman_socket);
      this.privileged = Boolean(config.privileged);
      this.job_memory_limit = config.job_memory_limit || "";
      this.job_cpu_limit = config.job_cpu_limit || "";
      this.shm_size_mb = String(
        config.shm_size_mb !== undefined ? config.shm_size_mb : 256
      );
      this.custom_ca_cert = "";
      this.custom_ca_cert_set = Boolean(config.custom_ca_cert_set);
      this.clear_custom_ca_cert = false;
      this.custom_runner_toml = config.custom_runner_toml || "";
      this.configured = Boolean(config.configured);
      this.customOpen = Boolean(this.custom_runner_toml);
    },
    validateConfigureModule() {
      this.clearErrors(this);
      let isValidationOk = true;

      if (this.mode === "cluster") {
        if (!this.gitlab_instance) {
          this.error.gitlab_instance = this.$t(
            "settings.gitlab_instance_required"
          );
          if (isValidationOk) {
            this.focusElement("gitlab_instance");
            isValidationOk = false;
          }
        }
      } else {
        if (!this.gitlab_url) {
          this.error.gitlab_url = this.$t("settings.gitlab_url_required");
          if (isValidationOk) {
            this.focusElement("gitlab_url");
            isValidationOk = false;
          }
        } else if (
          !this.gitlab_url.startsWith("https://") &&
          !this.gitlab_url.startsWith("http://")
        ) {
          this.error.gitlab_url = this.$t("settings.invalid_gitlab_url");
          if (isValidationOk) {
            this.focusElement("gitlab_url");
            isValidationOk = false;
          }
        }

        if (!this.runner_token && !this.runner_token_set) {
          this.error.runner_token = this.$t("settings.runner_token_required");
          if (isValidationOk) {
            this.focusElement("runner_token");
            isValidationOk = false;
          }
        }
      }

      if (!this.default_image) {
        this.error.default_image = this.$t("common.required");
        if (isValidationOk) {
          this.focusElement("default_image");
          isValidationOk = false;
        }
      }

      const conc = parseInt(this.concurrent, 10);
      if (isNaN(conc) || conc < 1 || conc > 64) {
        this.error.concurrent = this.$t("settings.invalid_concurrent");
        if (isValidationOk) {
          this.focusElement("concurrent");
          isValidationOk = false;
        }
      }

      const chk = parseInt(this.check_interval, 10);
      if (isNaN(chk) || chk < 0 || chk > 3600) {
        this.error.check_interval = this.$t("settings.invalid_check_interval");
        if (isValidationOk) {
          this.focusElement("check_interval");
          isValidationOk = false;
        }
      }

      const shm = parseInt(this.shm_size_mb, 10);
      if (isNaN(shm) || shm < 64 || shm > 8192) {
        this.error.shm_size_mb = this.$t("settings.invalid_shm_size");
        this.limitsOpen = true;
        if (isValidationOk) {
          this.focusElement("shm_size_mb");
          isValidationOk = false;
        }
      }

      if (
        this.job_memory_limit &&
        !/^[0-9]+[bkmgtBKMGT]?$/.test(this.job_memory_limit)
      ) {
        this.error.job_memory_limit = this.$t("settings.invalid_memory_limit");
        this.limitsOpen = true;
        if (isValidationOk) {
          this.focusElement("job_memory_limit");
          isValidationOk = false;
        }
      }

      if (
        this.job_cpu_limit &&
        !/^[0-9]+(\.[0-9]+)?$/.test(this.job_cpu_limit)
      ) {
        this.error.job_cpu_limit = this.$t("settings.invalid_cpu_limit");
        this.limitsOpen = true;
        if (isValidationOk) {
          this.focusElement("job_cpu_limit");
          isValidationOk = false;
        }
      }

      return isValidationOk;
    },
    configureModuleValidationFailed(validationErrors) {
      this.loading.configureModule = false;

      for (const validationError of validationErrors) {
        const param = validationError.parameter;
        this.error[param] = this.$t("settings." + validationError.error);
      }
      if (validationErrors.length) {
        this.focusElement(validationErrors[0].parameter);
      }
    },
    async configureModule() {
      const isValidationOk = this.validateConfigureModule();
      if (!isValidationOk) {
        return;
      }

      this.loading.configureModule = true;
      const taskAction = "configure-module";
      const eventId = this.getUuid();

      this.core.$root.$once(
        `${taskAction}-aborted-${eventId}`,
        this.configureModuleAborted
      );
      this.core.$root.$once(
        `${taskAction}-validation-failed-${eventId}`,
        this.configureModuleValidationFailed
      );
      this.core.$root.$once(
        `${taskAction}-completed-${eventId}`,
        this.configureModuleCompleted
      );

      const res = await to(
        this.createModuleTaskForApp(this.instanceName, {
          action: taskAction,
          data: {
            mode: this.mode,
            gitlab_instance:
              this.mode === "cluster" ? this.gitlab_instance : "",
            gitlab_url: this.mode === "manual" ? this.gitlab_url : "",
            runner_token: this.mode === "manual" ? this.runner_token : "",
            force_reregister: Boolean(this.force_reregister),
            runner_description: this.runner_description,
            runner_tags: this.runner_tags,
            run_untagged: Boolean(this.run_untagged),
            protected_only: Boolean(this.protected_only),
            concurrent: parseInt(this.concurrent, 10),
            check_interval: parseInt(this.check_interval, 10),
            default_image: this.default_image,
            pull_policy: this.pull_policy,
            expose_podman_socket: Boolean(this.expose_podman_socket),
            privileged: Boolean(this.privileged),
            job_memory_limit: this.job_memory_limit,
            job_cpu_limit: this.job_cpu_limit,
            shm_size_mb: parseInt(this.shm_size_mb, 10),
            custom_ca_cert: this.custom_ca_cert,
            clear_custom_ca_cert: Boolean(this.clear_custom_ca_cert),
            custom_runner_toml: this.custom_runner_toml,
          },
          extra: {
            title: this.$t("settings.configure_instance", {
              instance: this.instanceName,
            }),
            description: this.$t("common.processing"),
            eventId,
          },
        })
      );
      const err = res[0];

      if (err) {
        console.error(`error creating task ${taskAction}`, err);
        this.error.configureModule = this.getErrorMessage(err);
        this.loading.configureModule = false;
      }
    },
    configureModuleAborted(taskResult, taskContext) {
      console.error(`${taskContext.action} aborted`, taskResult);
      this.error.configureModule = this.$t("error.generic_error");
      this.loading.configureModule = false;
    },
    configureModuleCompleted() {
      this.loading.configureModule = false;
      this.getConfiguration();
    },
  },
};
</script>

<style scoped lang="scss">
@import "../styles/carbon-utils";

.mg-bottom-lg {
  margin-bottom: 1.5rem;
}

.mg-bottom-md {
  margin-bottom: 1rem;
}

.monospace-textarea ::v-deep textarea {
  font-family: "IBM Plex Mono", monospace;
}
</style>
