# Uzrailpass: kuzatilgan API (2026-12-22)

Rasmiy shartnoma **emas**: saytning brauzer so'rovlaridan kuzatilgan, o'zgarishi mumkin.
Limitlar va serverdan foydalanish huquqi tekshirilmagan. Tizimga kirmagan sessiyada tekshirilgan.

## Stansiya qidiruvi
`POST https://eticket.uzrailpass.uz/api/v1/handbook/stations/list`
So'rov: `{"name":"Buxom"}`. Javob: `data.stations[]{code,name}`, `error: null`. (Bot hozir ishlatmaydi.)

## Poyezd qidiruvi
`POST https://eticket.uzrailpass.uz/api/v3/handbook/trains/list`
```json
{"directions":{"forward":{"date":"2027-01-19","depStationCode":"2900000","arvStationCode":"2900800"}},"routeType":"INTERCITY"}
```
Javob: `data.directions.forward.trains[]`: `type, number, departureDate, arrivalDate, timeOnWay, brand,
originRoute, subRoute, cars, trainId, comment, providerType`. `cars[]{type,freeSeats,tariffs[]{classServiceType,freeSeats,tariff}}`.

## Cheklovlar
- Vagon va aniq joy so'rovi bu kuzatuvda **tekshirilmagan** (poyezd tanlash login so'raydi).
- Brauzer cookie va `X-XSRF-TOKEN` yuborgan; brauzerdan tashqarida zarurligi tekshirilmagan.
- Timeout, 429, 5xx va xato javoblar bo'sh natija emas.
