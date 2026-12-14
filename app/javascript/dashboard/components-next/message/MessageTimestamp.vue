<script setup>
import { computed } from 'vue';
import { fromUnixTime, isToday } from 'date-fns';
import { messageTimestamp } from 'shared/helpers/timeHelper';
import { useExactTimestamp } from 'shared/composables/useExactTimestamp';
import { useLocale } from 'shared/composables/useLocale';

const props = defineProps({
  createdAt: { type: Number, required: true },
  compact: { type: Boolean, default: false },
});

const { resolvedLocale } = useLocale();
const formatExactTimestamp = useExactTimestamp({ showSeconds: true });
const exactTime = computed(() => formatExactTimestamp(props.createdAt));

const timeFormatter = computed(
  () => new Intl.DateTimeFormat(resolvedLocale.value, { timeStyle: 'short' })
);
const dayFormatter = computed(
  () =>
    new Intl.DateTimeFormat(resolvedLocale.value, {
      day: 'numeric',
      month: 'short',
      calendar: 'gregory',
    })
);

const date = computed(() =>
  props.createdAt ? fromUnixTime(props.createdAt) : null
);
const readableTime = computed(() => {
  if (!date.value) return '';
  if (!props.compact) return messageTimestamp(props.createdAt, 'LLL d, h:mm a');

  const time = timeFormatter.value.format(date.value);
  return isToday(date.value)
    ? time
    : `${dayFormatter.value.format(date.value)} · ${time}`;
});
</script>

<template>
  <time
    v-tooltip.top="{
      content: exactTime,
      delay: { show: 500, hide: 0 },
    }"
    :datetime="date?.toISOString()"
  >
    {{ readableTime }}
  </time>
</template>
