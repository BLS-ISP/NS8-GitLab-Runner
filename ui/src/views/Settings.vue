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
    <cv-row v-if="configured && savedGitlabUrl">
      <cv-column>
        <NsInlineNotification
          :kind="runner_active ? 'success' : 'info'"
          :title="$t('settings.configured_banner_title')"
          :description="configuredStatusDescription"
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
            <div class="radio-group-wrapper mg-bottom-md">
              <label class="bx--label">{{ $t("settings.mode") }}</label>
              <cv-radio-group :vertical="true">
                <cv-radio-button
                  v-model="mode"
                  name="mode"
                  value="cluster"
                  :label="$t('settings.mode_cluster')"
                  :disabled="isFormDisabled"
                />
                <cv-radio-button
                  v-model="mode"
                  name="mode"
                  value="manual"
                  :label="$t('settings.mode_manual')"
                  :disabled="isFormDisabled"
                />
              </cv-radio-group>
            </div>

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
                :autoFilter="false"
                :autoHighlight="true"
                :title="$t('settings.gitlab_instance')"
                :label="$t('settings.choose_gitlab_instance')"
                :options="gitlab_instances_list"
                :clearFilterLabel="$t('settings.clear_selection')"
                :acceptUserInput="false"
                :showItemType="false"
                :invalid-message="error.gitlab_instance"
                :disabled="isFormDisabled"
                ref="gitlab_instance"
              />
              <NsInlineNotification
                v-if="
                  selectedClusterInstance && !selectedClusterInstance.compatible
                "
                kind="warning"
                :title="$t('settings.incompatible_gitlab_title')"
                :description="incompatibleClusterDescription"
                :showCloseButton="false"
              />
              <NsCheckbox
                v-if="configured && cluster_token_set"
                :label="$t('settings.force_reregister')"
                v-model="force_reregister"
                :disabled="isFormDisabled"
                value="force_reregister"
              />
            </template>

            <template v-else>
              <NsTextInput
                :label="$t('settings.gitlab_url')"
                v-model.trim="gitlab_url"
                placeholder="https://git.example.org"
                :helper-text="$t('settings.gitlab_url_helper')"
                :disabled="isFormDisabled"
                :invalid-message="error.gitlab_url"
                ref="gitlab_url"
              />
              <NsTextInput
                :label="$t('settings.runner_token')"
                type="password"
                v-model.trim="runner_token"
                placeholder="glrt-..."
                :helper-text="manualTokenHelperText"
                :disabled="isFormDisabled"
                :invalid-message="error.runner_token"
                ref="runner_token"
              />
            </template>

            <NsToggle
              :label="$t('settings.tls_skip_verify')"
              value="tls_skip_verify"
              :form-item="true"
              v-model="tls_skip_verify"
              :disabled="isFormDisabled"
              tooltipAlignment="start"
              tooltipDirection="top"
              ref="tls_skip_verify"
            >
              <template slot="tooltip">
                {{ $t("settings.tls_skip_verify_helper") }}
              </template>
              <template slot="text-left">{{
                $t("settings.disabled")
              }}</template>
              <template slot="text-right">{{
                $t("settings.enabled")
              }}</template>
            </NsToggle>

            <NsTextInput
              :label="$t('settings.runner_description')"
              v-model.trim="runner_description"
              placeholder="NS8 Podman Runner"
              :helper-text="$t('settings.runner_description_helper')"
              :disabled="isFormDisabled"
              :invalid-message="error.runner_description"
              ref="runner_description"
            />

            <template v-if="showRegistrationOptions">
              <NsTextInput
                :label="$t('settings.runner_tags')"
                v-model.trim="runner_tags"
                placeholder="linux,podman,high-cpu"
                :helper-text="$t('settings.runner_tags_helper')"
                :disabled="isFormDisabled"
                :invalid-message="error.runner_tags"
                ref="runner_tags"
              />
              <NsToggle
                :label="$t('settings.run_untagged')"
                value="run_untagged"
                :form-item="true"
                v-model="run_untagged"
                :disabled="isFormDisabled"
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
                :disabled="isFormDisabled"
                ref="protected_only"
              >
                <template slot="text-left">{{
                  $t("settings.disabled")
                }}</template>
                <template slot="text-right">{{
                  $t("settings.enabled")
                }}</template>
              </NsToggle>
            </template>

            <NsTextInput
              :label="$t('settings.concurrent')"
              type="number"
              v-model.trim="concurrent"
              placeholder="4"
              :helper-text="$t('settings.concurrent_helper')"
              :disabled="isFormDisabled"
              :invalid-message="error.concurrent"
              ref="concurrent"
            />
            <NsTextInput
              :label="$t('settings.check_interval')"
              type="number"
              v-model.trim="check_interval"
              placeholder="3"
              :helper-text="$t('settings.check_interval_helper')"
              :disabled="isFormDisabled"
              :invalid-message="error.check_interval"
              ref="check_interval"
            />
            <NsTextInput
              :label="$t('settings.default_image')"
              v-model.trim="default_image"
              placeholder="docker.io/library/alpine:latest"
              :helper-text="$t('settings.default_image_helper')"
              :disabled="isFormDisabled"
              :invalid-message="error.default_image"
              ref="default_image"
            />

            <div class="radio-group-wrapper mg-bottom-md">
              <label class="bx--label">{{ $t("settings.pull_policy") }}</label>
              <cv-radio-group :vertical="true">
                <cv-radio-button
                  v-model="pull_policy"
                  name="pull_policy"
                  value="if-not-present"
                  :label="$t('settings.pull_policy_if_not_present')"
                  :disabled="isFormDisabled"
                />
                <cv-radio-button
                  v-model="pull_policy"
                  name="pull_policy"
                  value="always"
                  :label="$t('settings.pull_policy_always')"
                  :disabled="isFormDisabled"
                />
                <cv-radio-button
                  v-model="pull_policy"
                  name="pull_policy"
                  value="never"
                  :label="$t('settings.pull_policy_never')"
                  :disabled="isFormDisabled"
                />
              </cv-radio-group>
            </div>

            <cv-accordion
              ref="accordion"
              class="mg-bottom-lg"
              @change="onAccordionChange"
            >
              <cv-accordion-item ref="limitsAccordionItem" :open="limitsOpen">
                <template slot="title">{{
                  $t("settings.advanced_limits_section")
                }}</template>
                <template slot="content">
                  <NsTextInput
                    :label="$t('settings.job_cpu_limit')"
                    v-model.trim="job_cpu_limit"
                    placeholder="2"
                    :helper-text="$t('settings.job_cpu_limit_helper')"
                    :disabled="isFormDisabled"
                    :invalid-message="error.job_cpu_limit"
                    ref="job_cpu_limit"
                  />
                  <NsTextInput
                    :label="$t('settings.job_memory_limit')"
                    v-model.trim="job_memory_limit"
                    placeholder="2g"
                    :helper-text="$t('settings.job_memory_limit_helper')"
                    :disabled="isFormDisabled"
                    :invalid-message="error.job_memory_limit"
                    ref="job_memory_limit"
                  />
                  <NsTextInput
                    :label="$t('settings.shm_size_mb')"
                    type="number"
                    v-model.trim="shm_size_mb"
                    placeholder="256"
                    :helper-text="$t('settings.shm_size_mb_helper')"
                    :disabled="isFormDisabled"
                    :invalid-message="error.shm_size_mb"
                    ref="shm_size_mb"
                  />
                  <NsToggle
                    :label="$t('settings.expose_podman_socket')"
                    value="expose_podman_socket"
                    :form-item="true"
                    v-model="expose_podman_socket"
                    :disabled="isFormDisabled"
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
                    :disabled="isFormDisabled"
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

              <cv-accordion-item ref="customAccordionItem" :open="customOpen">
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
                      :disabled="isFormDisabled"
                      :rows="5"
                      class="monospace-textarea"
                    />
                  </div>
                  <NsCheckbox
                    v-if="custom_ca_cert_set"
                    :label="$t('settings.clear_custom_ca_cert')"
                    v-model="clear_custom_ca_cert"
                    :disabled="isFormDisabled"
                    value="clear_custom_ca_cert"
                  />
                  <div class="bx--form-item mg-bottom-md">
                    <cv-text-area
                      :label="$t('settings.custom_runner_toml')"
                      v-model="custom_runner_toml"
                      placeholder='extra_hosts = ["git.internal:10.0.2.2"]'
                      :helper-text="$t('settings.custom_runner_toml_helper')"
                      :disabled="isFormDisabled"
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
              :disabled="isFormDisabled"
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

const LIMITS_FIELDS = new Set([
  "job_cpu_limit",
  "job_memory_limit",
  "shm_size_mb",
]);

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
      savedMode: "",
      savedInstance: "",
      savedGitlabUrl: "",
      gitlab_instance: "",
      gitlab_instances_list: [],
      gitlab_url: "",
      runner_token: "",
      runner_token_set: false,
      cluster_token_set: false,
      manual_token_set: false,
      tls_skip_verify: false,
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
      runner_active: false,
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
    isFormDisabled() {
      return this.loading.getConfiguration || this.loading.configureModule;
    },
    selectedClusterInstance() {
      if (!this.gitlab_instance) {
        return null;
      }
      return (
        this.gitlab_instances_list.find(
          (item) => item.value === this.gitlab_instance
        ) || null
      );
    },
    incompatibleClusterDescription() {
      if (!this.selectedClusterInstance) {
        return "";
      }
      if (!this.selectedClusterInstance.has_runneradm) {
        return this.$t("settings.incompatible_gitlab_update", {
          instance: this.selectedClusterInstance.value,
        });
      }
      return this.$t("settings.incompatible_gitlab_unconfigured", {
        instance: this.selectedClusterInstance.value,
      });
    },
    isLegacyManualTokenEntered() {
      if (this.mode !== "manual" || !this.runner_token) {
        return false;
      }
      return !/(?:^|-)glrt-|(?:^|-)glrtr-/.test(this.runner_token);
    },
    showRegistrationOptions() {
      return this.mode === "cluster" || this.isLegacyManualTokenEntered;
    },
    manualTokenHelperText() {
      if (this.isLegacyManualTokenEntered) {
        return this.$t("settings.legacy_token_detected_helper");
      }
      if (this.manual_token_set) {
        return this.$t("settings.runner_token_stored_helper");
      }
      return this.$t("settings.runner_token_helper");
    },
    configuredStatusDescription() {
      if (!this.runner_active) {
        return this.$t("settings.configured_service_inactive", {
          url: this.savedGitlabUrl,
        });
      }
      if (this.savedMode === "cluster" && this.savedInstance) {
        return this.$t("settings.configured_banner_cluster", {
          instance: this.savedInstance,
          url: this.savedGitlabUrl,
        });
      }
      return this.$t("settings.configured_banner_manual", {
        url: this.savedGitlabUrl,
      });
    },
  },
  watch: {
    mode(newVal) {
      if (newVal === "cluster") {
        if (!this.gitlab_instance && this.gitlab_instances_list.length) {
          this.gitlab_instance = this.gitlab_instances_list[0].value;
        }
        this.syncComboBoxLabels();
      }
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
    onAccordionChange(ev) {
      if (ev && Array.isArray(ev.state)) {
        this.limitsOpen = Boolean(ev.state[0]);
        this.customOpen = Boolean(ev.state[1]);
      }
    },
    openLimitsAccordion() {
      this.limitsOpen = true;
      if (
        this.$refs.limitsAccordionItem &&
        !this.$refs.limitsAccordionItem.dataOpen
      ) {
        this.$refs.limitsAccordionItem.toggle(true);
      }
    },
    syncComboBoxLabels() {
      this.$nextTick(() => {
        const comp = this.$refs.gitlab_instance;
        if (
          comp &&
          typeof comp.internalUpdateValue === "function" &&
          this.gitlab_instance
        ) {
          comp.internalUpdateValue(this.gitlab_instance);
        }
      });
    },
    focusField(fieldName) {
      if (LIMITS_FIELDS.has(fieldName)) {
        this.openLimitsAccordion();
      }
      this.$nextTick(() => {
        this.focusElement(fieldName);
      });
    },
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
      const resolvedMode =
        config.mode === "cluster" || config.mode === "manual"
          ? config.mode
          : this.gitlab_instances_list.length
          ? "cluster"
          : "manual";
      this.mode = resolvedMode;
      this.savedMode = resolvedMode;

      this.gitlab_instance =
        config.gitlab_instance ||
        (this.gitlab_instances_list.length
          ? this.gitlab_instances_list[0].value
          : "");
      this.savedInstance = config.gitlab_instance || "";

      this.gitlab_url = config.gitlab_url || "";
      this.savedGitlabUrl = config.gitlab_url || "";

      this.runner_token = "";
      this.runner_token_set = Boolean(config.runner_token_set);
      this.cluster_token_set = Boolean(config.cluster_token_set);
      this.manual_token_set = Boolean(config.manual_token_set);
      this.tls_skip_verify = Boolean(config.tls_skip_verify);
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
      this.pull_policy =
        config.pull_policy === "always" ||
        config.pull_policy === "if-not-present" ||
        config.pull_policy === "never"
          ? config.pull_policy
          : "if-not-present";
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
      this.runner_active = Boolean(config.runner_active);
      this.customOpen = Boolean(this.custom_runner_toml);

      if (this.mode === "cluster") {
        this.syncComboBoxLabels();
      }
    },
    normalizeManualInputs() {
      if (this.mode !== "manual") {
        return;
      }
      if (
        this.runner_token &&
        (this.runner_token.includes("--token") ||
          this.runner_token.includes("--registration-token"))
      ) {
        if (!this.gitlab_url) {
          const urlMatch = this.runner_token.match(
            /--url(?:=|\s+)['"]?([^\s'"]+)/
          );
          if (urlMatch) {
            this.gitlab_url = urlMatch[1].trim();
          }
        }
        const tokMatch = this.runner_token.match(
          /--(?:registration-)?token(?:=|\s+)['"]?([^\s'"]+)/
        );
        if (tokMatch) {
          this.runner_token = tokMatch[1].trim();
        }
      }
      if (this.gitlab_url && !/:\/\//.test(this.gitlab_url)) {
        this.gitlab_url = "https://" + this.gitlab_url;
      }
    },
    validateConfigureModule() {
      this.clearErrors(this);
      this.normalizeManualInputs();
      let isValidationOk = true;

      if (this.mode !== "cluster" && this.mode !== "manual") {
        this.mode = "manual";
      }

      if (this.mode === "cluster") {
        if (!this.gitlab_instance) {
          this.error.gitlab_instance = this.$t(
            "settings.gitlab_instance_required"
          );
          if (isValidationOk) {
            this.focusField("gitlab_instance");
            isValidationOk = false;
          }
        } else if (
          this.selectedClusterInstance &&
          !this.selectedClusterInstance.compatible
        ) {
          this.error.gitlab_instance = !this.selectedClusterInstance
            .has_runneradm
            ? this.$t("settings.gitlab_instance_update_required")
            : this.$t("settings.gitlab_instance_not_configured");
          if (isValidationOk) {
            this.focusField("gitlab_instance");
            isValidationOk = false;
          }
        }
      } else {
        if (!this.gitlab_url) {
          this.error.gitlab_url = this.$t("settings.gitlab_url_required");
          if (isValidationOk) {
            this.focusField("gitlab_url");
            isValidationOk = false;
          }
        } else if (
          (!this.gitlab_url.startsWith("https://") &&
            !this.gitlab_url.startsWith("http://")) ||
          /\s/.test(this.gitlab_url)
        ) {
          this.error.gitlab_url = this.$t("settings.invalid_gitlab_url");
          if (isValidationOk) {
            this.focusField("gitlab_url");
            isValidationOk = false;
          }
        }

        if (!this.runner_token && !this.manual_token_set) {
          this.error.runner_token = this.$t("settings.runner_token_required");
          if (isValidationOk) {
            this.focusField("runner_token");
            isValidationOk = false;
          }
        }
      }

      if (!this.default_image) {
        this.error.default_image = this.$t("common.required");
        if (isValidationOk) {
          this.focusField("default_image");
          isValidationOk = false;
        }
      }

      const conc = parseInt(this.concurrent, 10);
      if (isNaN(conc) || conc < 1 || conc > 64) {
        this.error.concurrent = this.$t("settings.invalid_concurrent");
        if (isValidationOk) {
          this.focusField("concurrent");
          isValidationOk = false;
        }
      }

      const chk = parseInt(this.check_interval, 10);
      if (isNaN(chk) || chk < 0 || chk > 3600) {
        this.error.check_interval = this.$t("settings.invalid_check_interval");
        if (isValidationOk) {
          this.focusField("check_interval");
          isValidationOk = false;
        }
      }

      const shm = parseInt(this.shm_size_mb, 10);
      if (isNaN(shm) || shm < 64 || shm > 8192) {
        this.error.shm_size_mb = this.$t("settings.invalid_shm_size");
        this.openLimitsAccordion();
        if (isValidationOk) {
          this.focusField("shm_size_mb");
          isValidationOk = false;
        }
      }

      if (
        this.job_memory_limit &&
        !/^[0-9]+[bkmgtBKMGT]?$/.test(this.job_memory_limit)
      ) {
        this.error.job_memory_limit = this.$t("settings.invalid_memory_limit");
        this.openLimitsAccordion();
        if (isValidationOk) {
          this.focusField("job_memory_limit");
          isValidationOk = false;
        }
      }

      if (
        this.job_cpu_limit &&
        !/^[0-9]+(\.[0-9]+)?$/.test(this.job_cpu_limit)
      ) {
        this.error.job_cpu_limit = this.$t("settings.invalid_cpu_limit");
        this.openLimitsAccordion();
        if (isValidationOk) {
          this.focusField("job_cpu_limit");
          isValidationOk = false;
        }
      }

      return isValidationOk;
    },
    configureModuleValidationFailed(validationErrors) {
      this.loading.configureModule = false;

      for (const validationError of validationErrors) {
        const param = validationError.parameter;
        const i18nKey = "settings." + validationError.error;
        const msg = this.$te(i18nKey)
          ? this.$t(i18nKey)
          : validationError.error;
        if (Object.prototype.hasOwnProperty.call(this.error, param)) {
          this.error[param] = msg;
        } else {
          this.error.configureModule = msg;
        }
      }
      if (validationErrors.length) {
        this.focusField(validationErrors[0].parameter);
      }
    },
    async configureModule() {
      const isValidationOk = this.validateConfigureModule();
      if (!isValidationOk) {
        return;
      }

      const safePullPolicy =
        this.pull_policy === "always" ||
        this.pull_policy === "if-not-present" ||
        this.pull_policy === "never"
          ? this.pull_policy
          : "if-not-present";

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
            tls_skip_verify: Boolean(this.tls_skip_verify),
            force_reregister: Boolean(this.force_reregister),
            runner_description: this.runner_description,
            runner_tags: this.runner_tags,
            run_untagged: Boolean(this.run_untagged),
            protected_only: Boolean(this.protected_only),
            concurrent: parseInt(this.concurrent, 10),
            check_interval: parseInt(this.check_interval, 10),
            default_image: this.default_image,
            pull_policy: safePullPolicy,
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

.radio-group-wrapper {
  display: flex;
  flex-direction: column;
}

.monospace-textarea ::v-deep textarea {
  font-family: "IBM Plex Mono", monospace;
}
</style>
