
# ==========================================
# Stage 1: Dependencies
# ==========================================
FROM node:24-alpine AS deps

WORKDIR /app

RUN apk add --no-cache libc6-compat

COPY package.json package-lock.json ./
RUN npm ci


# ==========================================
# Stage 2: Build the Next.js application
# ==========================================
FROM node:24-alpine AS builder

WORKDIR /app

COPY --from=deps /app/node_modules ./node_modules
COPY . .

ENV NEXT_TELEMETRY_DISABLED=1

RUN npm run build


# ==========================================
# Stage 3: Production runtime
# ==========================================
FROM node:24-alpine AS runner

WORKDIR /app

ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV PORT=3000
ENV HOSTNAME=0.0.0.0

# Create a non-root user for security
RUN addgroup -S nodejs && adduser -S nextjs -G nodejs

# Copy standalone production runtime
COPY --from=builder /app/.next/standalone ./

# Copy static assets needed by the application
COPY --from=builder /app/.next/static ./.next/static
COPY --from=builder /app/public ./public

# Give the runtime user ownership of the application
RUN mkdir -p .next/cache && chown -R nextjs:nodejs /app

USER nextjs

EXPOSE 3000

CMD ["node", "server.js"]
