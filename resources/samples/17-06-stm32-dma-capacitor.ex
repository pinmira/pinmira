name: «STM32_DMA_Kondansator¦STM32_DMA_Capacitor»
title: «STM32: Saniyede 100.000 ölçümle kondansatör ölç (ADC ve DMA)¦STM32: Measure a capacitor with 100,000 samples a second (ADC and DMA)»
cat: families
boards: stm32
parts: «10 kΩ direnç, 2 nF ile 20 nF arası kondansatör¦10 kΩ resistor, capacitor between 2 nF and 20 nF»
wiring: «PB6 → 10 kΩ → PA0; kondansatör PA0 ile GND arasında¦PB6 → 10 kΩ → PA0; capacitor between PA0 and GND»
about: «PB6'daki kare dalga kondansatörü direnç üzerinden doldurur; dolma süresi değerini verir. Ölçümü üç donanım birlikte yapar: TIM3 her 10 µs'de ADC'yi başlatır, DMA sonucu belleğe taşır. İşlemci hiç karışmadığı için aralıklar tam eşittir. STM32F1 ve STM32F4 içindir; öteki ailelerde DMA kanalının adı başkadır.¦A square wave on PB6 charges the capacitor through the resistor, and the charging time tells its value. Three pieces of hardware measure together: TIM3 starts the ADC every 10 µs and the DMA carries the result into memory. The processor takes no part, so the spacing is perfectly even. For STM32F1 and STM32F4; in other families the DMA channel has another name.»
try: «Grafiği aç ve dolma eğrisini gör. Kondansatöre bir ikincisini paralel bağla: değerler toplanır. Dirençle kondansatörü çıkarıp PB6'yı doğrudan PA0'a bağlarsan dik kenarlı kare dalga görürsün.¦Open the plotter and look at the charging curve. Put a second capacitor in parallel: the values add up. Connect PB6 straight to PA0 without the parts and you see a square wave with steep edges.»
---
#include "stm32yyxx_ll_tim.h"

const int N = 600, «HIZ¦RATE» = 100000;  // «Saniyede ölçüm¦Samples per second»
const float OHM = 10000;
uint16_t «olcum¦samples»[N];
ADC_HandleTypeDef adc = {};
DMA_HandleTypeDef dma = {};
HardwareTimer «saat¦pace», «kare¦square»;

bool «adcKur¦startAdc»() {
  analogRead(PA0);  // «Pini ve ADC saatini hazırlar.¦Prepares the pin and the clock of the ADC.»
  __HAL_RCC_ADC1_CLK_ENABLE();
#if defined(STM32F1xx)
  __HAL_RCC_DMA1_CLK_ENABLE();
  dma.Instance = DMA1_Channel1;
#elif defined(STM32F4xx)
  __HAL_RCC_DMA2_CLK_ENABLE();
  dma.Instance = DMA2_Stream0;
  dma.Init.Channel = DMA_CHANNEL_0;
#else
#error «Bu ornek yalniz STM32F1 ve STM32F4 icindir.¦This example is only for STM32F1 and STM32F4.»
#endif
  dma.Init.Direction = DMA_PERIPH_TO_MEMORY;
  dma.Init.PeriphInc = DMA_PINC_DISABLE;
  dma.Init.MemInc = DMA_MINC_ENABLE;  // «Her sonuç dizinin sıradaki yerine¦Each result goes to the next place of the array»
  dma.Init.PeriphDataAlignment = DMA_PDATAALIGN_HALFWORD;
  dma.Init.MemDataAlignment = DMA_MDATAALIGN_HALFWORD;
  dma.Init.Mode = DMA_NORMAL;
  dma.Init.Priority = DMA_PRIORITY_HIGH;
  if (HAL_DMA_Init(&dma) != HAL_OK) return false;
  __HAL_LINKDMA(&adc, DMA_Handle, dma);

  adc.Instance = ADC1;
  adc.Init.DataAlign = ADC_DATAALIGN_RIGHT;
  adc.Init.NbrOfConversion = 1;
  adc.Init.ExternalTrigConv = ADC_EXTERNALTRIGCONV_T3_TRGO;
  ADC_ChannelConfTypeDef «kanal¦channel» = {};
  «kanal¦channel».Channel = ADC_CHANNEL_0;  // PA0
  «kanal¦channel».Rank = 1;
#ifdef STM32F1xx
  «kanal¦channel».SamplingTime = ADC_SAMPLETIME_28CYCLES_5;
#else
  adc.Init.ClockPrescaler = ADC_CLOCK_SYNC_PCLK_DIV4;
  adc.Init.Resolution = ADC_RESOLUTION_12B;
  adc.Init.ExternalTrigConvEdge = ADC_EXTERNALTRIGCONVEDGE_RISING;
  «kanal¦channel».SamplingTime = ADC_SAMPLETIME_56CYCLES;
#endif
  if (HAL_ADC_Init(&adc) != HAL_OK || HAL_ADC_ConfigChannel(&adc, &«kanal¦channel») != HAL_OK) return false;
#ifdef STM32F1xx
  HAL_ADCEx_Calibration_Start(&adc);
#endif
  return true;
}

bool «olc¦sample»() {
  if (HAL_ADC_Start_DMA(&adc, (uint32_t *)«olcum¦samples», N) != HAL_OK) return false;
  uint32_t t = millis();
  while (__HAL_DMA_GET_COUNTER(&dma) > 0 && millis() - t < 100) {}  // «6 ms sürer; burada başka iş de yapılabilirdi.¦Takes 6 ms; other work could be done here.»
  bool «bitti¦done» = __HAL_DMA_GET_COUNTER(&dma) == 0;
  HAL_ADC_Stop_DMA(&adc);
  return «bitti¦done»;
}

// «Yükselen eğrinin bu düzeyi geçtiği yer; iki ölçüm arası doğru sayılır.¦Where the rising curve passes this level; between two samples it counts as a straight line.»
float «gecis¦crossing»(int &i, float «duzey¦level») {
  for (; i < N - 1; i++)
    if («olcum¦samples»[i] < «duzey¦level» && «olcum¦samples»[i + 1] >= «duzey¦level») return i + («duzey¦level» - «olcum¦samples»[i]) / («olcum¦samples»[i + 1] - «olcum¦samples»[i]);
  return -1;
}

void setup() {
  Serial.begin(115200);
  «kare¦square».setup(TIM4);
  «kare¦square».setPWM(1, PB6, 500, 50);
  «saat¦pace».setup(TIM3);
  «saat¦pace».setOverflow(«HIZ¦RATE», HERTZ_FORMAT);
  LL_TIM_SetTriggerOutput(TIM3, LL_TIM_TRGO_UPDATE);  // «Her taşmada ADC'ye “ölç” der.¦Tells the ADC to measure at every overflow.»
  «saat¦pace».resume();
  if (!«adcKur¦startAdc»()) Serial.println("«ADC kurulamadi¦could not start the ADC»");
}

void loop() {
  if (!«olc¦sample»()) {
    Serial.println("«olcum gelmedi¦no samples»");
    delay(1000);
    return;
  }
  uint16_t «enCok¦highest» = 0;
  for (uint16_t v : «olcum¦samples») «enCok¦highest» = max(«enCok¦highest», v);
  int i = 0;
  float «on¦ten» = «gecis¦crossing»(i, 0.1f * «enCok¦highest»);
  int «ilk¦first» = max(i - 10, 0);
  float «doksan¦ninety» = «gecis¦crossing»(i, 0.9f * «enCok¦highest»);
  if («on¦ten» < 0 || «doksan¦ninety» < 0 || «enCok¦highest» < 500) {
    Serial.println("«dolma gorulmedi: kablolara bak¦no charging seen: check the wires»");
  } else {
    for (int k = «ilk¦first»; k < «ilk¦first» + 120 && k < N; k++) {
      Serial.print("mV:");
      Serial.println(«olcum¦samples»[k] * 3300L / 4095);
    }
    // «%10'dan %90'a geçiş 2,197 × R × C sürer.¦Going from 10 % to 90 % takes 2.197 × R × C.»
    float nF = («doksan¦ninety» - «on¦ten») / «HIZ¦RATE» / 2.197f / OHM * 1e9f;
    Serial.print("«kondansator¦capacitor» ");
    Serial.print(nF, 1);
    Serial.println(" nF");
  }
  delay(2000);
}
