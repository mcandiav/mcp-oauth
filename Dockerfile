FROM node:22-alpine

RUN apk add --no-cache git

WORKDIR /app

COPY package*.json ./

RUN npm install --omit=dev

COPY . .

RUN chown -R 1000:1000 /app

USER 1000:1000

EXPOSE 8787

CMD ["npm","start"]
