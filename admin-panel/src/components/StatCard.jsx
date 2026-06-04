import { TrendingUp, TrendingDown } from 'lucide-react';

export default function StatCard({ title, value, subtitle, icon: Icon, trend, trendValue, color = 'primary' }) {
  const colorMap = {
    primary: 'from-primary-400 to-primary-600',
    green: 'from-emerald-400 to-emerald-600',
    blue: 'from-blue-400 to-blue-600',
    purple: 'from-purple-400 to-purple-600',
    red: 'from-red-400 to-red-600',
    orange: 'from-orange-400 to-orange-600',
  };

  const bgMap = {
    primary: 'bg-primary-500/10',
    green: 'bg-emerald-500/10',
    blue: 'bg-blue-500/10',
    purple: 'bg-purple-500/10',
    red: 'bg-red-500/10',
    orange: 'bg-orange-500/10',
  };

  return (
    <div className="bg-dark-900 border border-dark-700 rounded-xl p-5 hover:border-dark-600 transition-colors">
      <div className="flex items-start justify-between mb-3">
        <div className={`p-2.5 rounded-lg ${bgMap[color]}`}>
          <Icon size={20} className={`bg-gradient-to-br ${colorMap[color]} bg-clip-text`} style={{ color: color === 'primary' ? '#f59e0b' : color === 'green' ? '#34d399' : color === 'blue' ? '#60a5fa' : color === 'purple' ? '#a78bfa' : color === 'red' ? '#f87171' : '#fb923c' }} />
        </div>
        {trend && (
          <div className={`flex items-center gap-1 text-xs font-medium ${trend === 'up' ? 'text-emerald-400' : 'text-red-400'}`}>
            {trend === 'up' ? <TrendingUp size={14} /> : <TrendingDown size={14} />}
            {trendValue}
          </div>
        )}
      </div>
      <p className="text-2xl font-bold text-white">{value}</p>
      <p className="text-sm text-dark-400 mt-0.5">{title}</p>
      {subtitle && <p className="text-xs text-dark-500 mt-1">{subtitle}</p>}
    </div>
  );
}
