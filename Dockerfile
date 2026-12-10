FROM node:22-alpine

RUN apk add --no-cache git \
  && addgroup -g 33 -S shared \
  && adduser -u 33 -S -G shared -H -D shared

WORKDIR /app

COPY package*.json ./

RUN npm install --omit=dev

COPY . .

RUN chown -R shared:shared /app

USER 33:33

EXPOSE 8787

CMD ["npm","start"]
