import SourceDialog from '@/components/SourceDialog'
export default function PageHeader({ title, subtitle, screen, children, badge }) {
  return (
    <div className="no-print mb-4 flex flex-wrap items-start justify-between gap-3">
      <div>
        <h1 className="flex items-center gap-2 text-xl font-semibold">{title}{badge}</h1>
        {subtitle && <p className="mt-0.5 max-w-3xl text-sm text-muted-foreground">{subtitle}</p>}
      </div>
      <div className="flex items-center gap-2">{children}{screen && <SourceDialog screen={screen} />}</div>
    </div>
  )
}
