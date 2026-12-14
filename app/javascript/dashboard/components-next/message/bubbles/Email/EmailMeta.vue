<script setup>
import { computed } from 'vue';
import MessageTimestamp from '../../MessageTimestamp.vue';
import { MESSAGE_STATUS } from '../../constants';
import { useMessageContext } from '../../provider.js';

const { contentAttributes, createdAt, status, sender } = useMessageContext();

const hasError = computed(() => {
  return status.value === MESSAGE_STATUS.FAILED;
});

const fromEmail = computed(() => {
  return contentAttributes.value?.email?.from ?? [];
});

const toEmail = computed(() => {
  const { toEmails, email } = contentAttributes.value;
  return email?.to ?? toEmails ?? [];
});

const ccEmail = computed(() => {
  return (
    contentAttributes.value?.ccEmails ??
    contentAttributes.value?.email?.cc ??
    []
  );
});

const senderName = computed(() => {
  const fromAddress = fromEmail.value[0];
  // An imported email can have a different author from the conversation contact.
  if (fromAddress && fromAddress !== sender.value?.email) return null;

  return sender.value?.name;
});

const senderAddress = computed(
  () => fromEmail.value[0] ?? sender.value?.email ?? ''
);

const bccEmail = computed(() => {
  return (
    contentAttributes.value?.bccEmails ??
    contentAttributes.value?.email?.bcc ??
    []
  );
});

const subject = computed(() => {
  return contentAttributes.value?.email?.subject ?? '';
});

const showMeta = computed(() => {
  return (
    senderName.value ||
    senderAddress.value ||
    createdAt.value ||
    toEmail.value.length ||
    ccEmail.value.length ||
    bccEmail.value.length ||
    subject.value
  );
});
</script>

<template>
  <section
    v-show="showMeta"
    class="space-y-1 rtl:pl-9 ltr:pr-9 text-sm break-words"
    :class="hasError ? 'text-n-ruby-11' : 'text-n-slate-11'"
  >
    <template v-if="showMeta">
      <div
        v-if="senderName || senderAddress || createdAt"
        class="flex flex-wrap items-baseline gap-x-2 gap-y-0.5"
        :class="hasError ? 'text-n-ruby-11' : 'text-n-slate-12'"
      >
        <span v-if="senderName || senderAddress" class="font-semibold">
          {{ senderName || senderAddress }}
        </span>
        <MessageTimestamp
          v-if="createdAt"
          :created-at="createdAt"
          compact
          class="whitespace-nowrap text-xs font-normal text-gray-500 dark:text-n-slate-11"
        />
        <span v-if="senderName && fromEmail[0]" class="text-n-slate-11">
          {{ `<${fromEmail[0]}>` }}
        </span>
      </div>
      <div v-if="toEmail.length">
        {{ $t('EMAIL_HEADER.TO') }}: {{ toEmail.join(', ') }}
      </div>
      <div v-if="ccEmail.length">
        {{ $t('EMAIL_HEADER.CC') }}:
        {{ ccEmail.join(', ') }}
      </div>
      <div v-if="bccEmail.length">
        {{ $t('EMAIL_HEADER.BCC') }}:
        {{ bccEmail.join(', ') }}
      </div>
      <div v-if="subject">
        {{ $t('EMAIL_HEADER.SUBJECT') }}:
        {{ subject }}
      </div>
    </template>
  </section>
</template>
