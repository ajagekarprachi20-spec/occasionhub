import { randomUUID } from 'crypto';
import cors from 'cors';
import dotenv from 'dotenv';
import express from 'express';
import rateLimit from 'express-rate-limit';
import helmet from 'helmet';

dotenv.config();

type FoodType = 'veg' | 'nonveg' | 'mixed';
type BookingStatus = 'pending' | 'approved' | 'rejected';

interface CateringPackage {
  id: string;
  vendorId: string;
  packageName: string;
  eventType: string;
  foodType: FoodType;
  peopleCount: number;
  price: number;
  description: string;
  imageUrl: string;
  createdAt: string;
}

interface MenuItem {
  id: string;
  vendorId: string;
  itemName: string;
  price: number;
  type: FoodType;
  isPopular: boolean;
}

interface GalleryPost {
  id: string;
  vendorId: string;
  title: string;
  imageUrl: string;
  createdAt: string;
}

interface Review {
  id: string;
  userId: string;
  userName: string;
  rating: number;
  comment: string;
  createdAt: string;
}

interface Booking {
  id: string;
  packageId: string;
  packageName: string;
  vendorId: string;
  userId: string;
  eventType: string;
  guestCount: number;
  eventDate: string;
  status: BookingStatus;
  createdAt: string;
}

const packages: CateringPackage[] = [
  {
    id: randomUUID(),
    vendorId: 'vendor-saffron',
    packageName: 'Saffron Wedding Feast',
    eventType: 'Wedding',
    foodType: 'mixed',
    peopleCount: 250,
    price: 185000,
    description:
      'A premium buffet with live counters, plated starters, dessert island, and event captain support.',
    imageUrl: 'https://images.unsplash.com/photo-1555244162-803834f70033?auto=format&fit=crop&w=1200&q=80',
    createdAt: '2026-04-20T09:00:00.000Z',
  },
  {
    id: randomUUID(),
    vendorId: 'vendor-royal',
    packageName: 'Royal Veg Celebration',
    eventType: 'Engagement',
    foodType: 'veg',
    peopleCount: 150,
    price: 92000,
    description:
      'A colorful vegetarian spread with fusion chaats, regional mains, and a mocktail station.',
    imageUrl: 'https://images.unsplash.com/photo-1547592180-85f173990554?auto=format&fit=crop&w=1200&q=80',
    createdAt: '2026-04-18T14:30:00.000Z',
  },
  {
    id: randomUUID(),
    vendorId: 'vendor-flame',
    packageName: 'After-Party Grill Menu',
    eventType: 'Reception',
    foodType: 'nonveg',
    peopleCount: 120,
    price: 74000,
    description:
      'Focused on grills, finger foods, quick mains, and late-night service for energetic celebrations.',
    imageUrl: 'https://images.unsplash.com/photo-1528605248644-14dd04022da1?auto=format&fit=crop&w=1200&q=80',
    createdAt: '2026-04-15T11:45:00.000Z',
  },
];

const menuItems: MenuItem[] = [
  {
    id: randomUUID(),
    vendorId: 'vendor-saffron',
    itemName: 'Paneer Tikka Skewers',
    price: 260,
    type: 'veg',
    isPopular: true,
  },
  {
    id: randomUUID(),
    vendorId: 'vendor-flame',
    itemName: 'Smoked Butter Chicken',
    price: 360,
    type: 'nonveg',
    isPopular: true,
  },
  {
    id: randomUUID(),
    vendorId: 'vendor-royal',
    itemName: 'Live Chaat Counter',
    price: 180,
    type: 'veg',
    isPopular: false,
  },
  {
    id: randomUUID(),
    vendorId: 'vendor-saffron',
    itemName: 'Mediterranean Mezze Table',
    price: 320,
    type: 'mixed',
    isPopular: true,
  },
];

const galleryPosts: GalleryPost[] = [
  {
    id: randomUUID(),
    vendorId: 'vendor-saffron',
    title: 'Sunset wedding buffet setup',
    imageUrl: 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1200&q=80',
    createdAt: '2026-04-22T10:00:00.000Z',
  },
  {
    id: randomUUID(),
    vendorId: 'vendor-royal',
    title: 'Signature dessert station',
    imageUrl: 'https://images.unsplash.com/photo-1464306076886-da185f6a9d05?auto=format&fit=crop&w=1200&q=80',
    createdAt: '2026-04-19T08:15:00.000Z',
  },
  {
    id: randomUUID(),
    vendorId: 'vendor-flame',
    title: 'Reception grill counter',
    imageUrl: 'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=1200&q=80',
    createdAt: '2026-04-16T16:20:00.000Z',
  },
];

const reviews: Review[] = [
  {
    id: randomUUID(),
    userId: 'user-101',
    userName: 'Aarohi',
    rating: 5,
    comment: 'Super smooth service and the live counters were the highlight of our engagement night.',
    createdAt: '2026-04-25T12:30:00.000Z',
  },
  {
    id: randomUUID(),
    userId: 'user-102',
    userName: 'Karan',
    rating: 4,
    comment: 'Strong coordination and clean presentation. We only adjusted one dessert item on the final list.',
    createdAt: '2026-04-24T07:40:00.000Z',
  },
  {
    id: randomUUID(),
    userId: 'user-103',
    userName: 'Nisha',
    rating: 5,
    comment: 'Great tasting menu and very reliable timing for guest service.',
    createdAt: '2026-04-21T15:10:00.000Z',
  },
];

const bookings: Booking[] = [
  {
    id: randomUUID(),
    packageId: packages[0].id,
    packageName: packages[0].packageName,
    vendorId: packages[0].vendorId,
    userId: 'user-101',
    eventType: packages[0].eventType,
    guestCount: 220,
    eventDate: '2026-05-14T00:00:00.000Z',
    status: 'pending',
    createdAt: '2026-04-26T09:00:00.000Z',
  },
  {
    id: randomUUID(),
    packageId: packages[1].id,
    packageName: packages[1].packageName,
    vendorId: packages[1].vendorId,
    userId: 'user-104',
    eventType: packages[1].eventType,
    guestCount: 140,
    eventDate: '2026-05-20T00:00:00.000Z',
    status: 'approved',
    createdAt: '2026-04-23T11:00:00.000Z',
  },
];

const app = express();
const port = Number(process.env.PORT || 5000);

app.use(helmet());
app.use(
  rateLimit({
    windowMs: Number(process.env.RATE_LIMIT_WINDOW_MS || 900000),
    max: Number(process.env.RATE_LIMIT_MAX_REQUESTS || 120),
    standardHeaders: true,
    legacyHeaders: false,
  }),
);
app.use(
  cors({
    origin: process.env.FRONTEND_URL || '*',
    credentials: true,
  }),
);
app.use(express.json({ limit: '2mb' }));

app.get('/health', (_req, res) => {
  res.json({
    status: 'ok',
    module: 'catering',
    timestamp: new Date().toISOString(),
  });
});

app.get('/api/catering/overview', (_req, res) => {
  const averageRating =
    reviews.reduce((sum, review) => sum + review.rating, 0) /
    Math.max(reviews.length, 1);

  res.json({
    hero: {
      title: 'Curated catering for weddings, receptions, and intimate celebrations',
      subtitle:
        'Use this backend to drive packages, menus, gallery posts, reviews, and booking approvals from one place.',
    },
    metrics: {
      packages: packages.length,
      menuItems: menuItems.length,
      bookings: bookings.length,
      averageRating: Number(averageRating.toFixed(1)),
    },
    featuredPackage: packages[0],
  });
});

app.get('/api/catering/packages', (req, res) => {
  const eventType = normalizeText(req.query.eventType);
  const foodType = normalizeText(req.query.foodType);

  const filtered = packages.filter((item) => {
    const matchesEvent =
      !eventType || item.eventType.toLowerCase() === eventType.toLowerCase();
    const matchesFood =
      !foodType || item.foodType.toLowerCase() === foodType.toLowerCase();
    return matchesEvent && matchesFood;
  });

  res.json(filtered);
});

app.get('/api/catering/packages/:id', (req, res) => {
  const item = packages.find((entry) => entry.id === req.params.id);
  if (!item) {
    res.status(404).json({ error: 'Package not found' });
    return;
  }

  res.json(item);
});

app.post('/api/catering/packages', (req, res) => {
  const packageName = normalizeText(req.body.packageName);
  const vendorId = normalizeText(req.body.vendorId || 'vendor-demo');

  if (!packageName) {
    res.status(400).json({ error: 'packageName is required' });
    return;
  }

  const created: CateringPackage = {
    id: randomUUID(),
    vendorId,
    packageName,
    eventType: normalizeText(req.body.eventType || 'Celebration'),
    foodType: normalizeFoodType(req.body.foodType),
    peopleCount: normalizeNumber(req.body.peopleCount, 100),
    price: normalizeNumber(req.body.price, 0),
    description: normalizeText(req.body.description),
    imageUrl: normalizeText(req.body.imageUrl),
    createdAt: new Date().toISOString(),
  };

  packages.unshift(created);
  res.status(201).json(created);
});

app.delete('/api/catering/packages/:id', (req, res) => {
  const removed = removeById(packages, req.params.id);
  if (!removed) {
    res.status(404).json({ error: 'Package not found' });
    return;
  }

  res.status(204).send();
});

app.get('/api/catering/menu', (req, res) => {
  const filterType = normalizeText(req.query.type);
  const filtered =
    filterType && filterType !== 'all'
      ? menuItems.filter((item) => item.type === normalizeFoodType(filterType))
      : menuItems;

  res.json(filtered);
});

app.post('/api/catering/menu', (req, res) => {
  const itemName = normalizeText(req.body.itemName);
  if (!itemName) {
    res.status(400).json({ error: 'itemName is required' });
    return;
  }

  const created: MenuItem = {
    id: randomUUID(),
    vendorId: normalizeText(req.body.vendorId || 'vendor-demo'),
    itemName,
    price: normalizeNumber(req.body.price, 0),
    type: normalizeFoodType(req.body.type),
    isPopular: Boolean(req.body.isPopular),
  };

  menuItems.unshift(created);
  res.status(201).json(created);
});

app.delete('/api/catering/menu/:id', (req, res) => {
  const removed = removeById(menuItems, req.params.id);
  if (!removed) {
    res.status(404).json({ error: 'Menu item not found' });
    return;
  }

  res.status(204).send();
});

app.get('/api/catering/posts', (req, res) => {
  const vendorId = normalizeText(req.query.vendorId);
  const filtered = vendorId
      ? galleryPosts.filter((post) => post.vendorId === vendorId)
      : galleryPosts;

  res.json(filtered);
});

app.post('/api/catering/posts', (req, res) => {
  const title = normalizeText(req.body.title);
  if (!title) {
    res.status(400).json({ error: 'title is required' });
    return;
  }

  const created: GalleryPost = {
    id: randomUUID(),
    vendorId: normalizeText(req.body.vendorId || 'vendor-demo'),
    title,
    imageUrl: normalizeText(req.body.imageUrl),
    createdAt: new Date().toISOString(),
  };

  galleryPosts.unshift(created);
  res.status(201).json(created);
});

app.delete('/api/catering/posts/:id', (req, res) => {
  const removed = removeById(galleryPosts, req.params.id);
  if (!removed) {
    res.status(404).json({ error: 'Gallery post not found' });
    return;
  }

  res.status(204).send();
});

app.get('/api/catering/reviews', (_req, res) => {
  res.json(reviews);
});

app.post('/api/catering/reviews', (req, res) => {
  const comment = normalizeText(req.body.comment);
  if (!comment) {
    res.status(400).json({ error: 'comment is required' });
    return;
  }

  const created: Review = {
    id: randomUUID(),
    userId: normalizeText(req.body.userId || 'guest-user'),
    userName: normalizeText(req.body.userName || 'Guest'),
    rating: clamp(normalizeNumber(req.body.rating, 5), 1, 5),
    comment,
    createdAt: new Date().toISOString(),
  };

  reviews.unshift(created);
  res.status(201).json(created);
});

app.get('/api/catering/bookings', (req, res) => {
  const vendorId = normalizeText(req.query.vendorId);
  const userId = normalizeText(req.query.userId);
  const status = normalizeText(req.query.status);

  const filtered = bookings.filter((booking) => {
    const matchesVendor = !vendorId || booking.vendorId === vendorId;
    const matchesUser = !userId || booking.userId === userId;
    const matchesStatus = !status || booking.status === status;
    return matchesVendor && matchesUser && matchesStatus;
  });

  res.json(filtered);
});

app.post('/api/catering/bookings', (req, res) => {
  const packageId = normalizeText(req.body.packageId);
  const userId = normalizeText(req.body.userId || 'guest-user');
  const selectedPackage = packages.find((item) => item.id === packageId);

  if (!selectedPackage) {
    res.status(400).json({ error: 'A valid packageId is required' });
    return;
  }

  const created: Booking = {
    id: randomUUID(),
    packageId: selectedPackage.id,
    packageName: selectedPackage.packageName,
    vendorId: selectedPackage.vendorId,
    userId,
    eventType: selectedPackage.eventType,
    guestCount: normalizeNumber(req.body.guestCount, selectedPackage.peopleCount),
    eventDate: normalizeDate(req.body.eventDate),
    status: 'pending',
    createdAt: new Date().toISOString(),
  };

  bookings.unshift(created);
  res.status(201).json(created);
});

app.patch('/api/catering/bookings/:id/status', (req, res) => {
  const booking = bookings.find((entry) => entry.id === req.params.id);
  if (!booking) {
    res.status(404).json({ error: 'Booking not found' });
    return;
  }

  booking.status = normalizeBookingStatus(req.body.status);
  res.json(booking);
});

app.use((_req, res) => {
  res.status(404).json({
    error: 'Route not found',
    hint: 'Use /api/catering/* endpoints for the catering module backend.',
  });
});

app.listen(port, () => {
  console.log(`OccasionHub catering backend is running on http://localhost:${port}`);
});

function normalizeText(value: unknown): string {
  return typeof value === 'string' ? value.trim() : '';
}

function normalizeNumber(value: unknown, fallback: number): number {
  if (typeof value === 'number' && Number.isFinite(value)) {
    return value;
  }

  if (typeof value === 'string') {
    const parsed = Number(value);
    if (Number.isFinite(parsed)) {
      return parsed;
    }
  }

  return fallback;
}

function normalizeFoodType(value: unknown): FoodType {
  const text = normalizeText(value).toLowerCase();
  if (text === 'veg' || text === 'nonveg' || text === 'mixed') {
    return text;
  }

  return 'mixed';
}

function normalizeBookingStatus(value: unknown): BookingStatus {
  const text = normalizeText(value).toLowerCase();
  if (text === 'approved' || text === 'rejected' || text === 'pending') {
    return text;
  }

  return 'pending';
}

function normalizeDate(value: unknown): string {
  const text = normalizeText(value);
  const parsed = text ? Date.parse(text) : Number.NaN;
  return Number.isNaN(parsed) ? new Date().toISOString() : new Date(parsed).toISOString();
}

function clamp(value: number, min: number, max: number): number {
  return Math.min(max, Math.max(min, value));
}

function removeById<T extends { id: string }>(items: T[], id: string): boolean {
  const index = items.findIndex((item) => item.id === id);
  if (index < 0) {
    return false;
  }

  items.splice(index, 1);
  return true;
}

export default app;
